defmodule Jutsu.Git.RepoSyncWorker do
  @moduledoc """
  Oban worker that syncs git repository state to the database after push operations.
  Handles large repositories by streaming git log output and batch-inserting records.
  """

  use Oban.Worker,
    queue: :sync,
    max_attempts: 3,
    unique: [period: 60, fields: [:args], keys: [:repository_id]]

  alias Jutsu.Git.Storage
  alias Jutsu.Repos
  alias Jutsu.Repos.{Bookmarks, Files}
  alias Jutsu.Accounts
  alias Jutsu.Repo

  require Logger

  @batch_size 5000
  @insert_concurrency 4
  @commit_log_format "%H|%P|%s|%an|%ae|%aI"

  @doc """
  Cancel all pending/running sync jobs for a repository.
  Called when a repository is being deleted.
  """
  def cancel_for_repository(repository_id) do
    import Ecto.Query

    job_ids =
      from(j in Oban.Job,
        where: j.worker == "Jutsu.Git.RepoSyncWorker",
        where: j.state in ["available", "scheduled", "executing", "retryable"],
        where: fragment("?->>'repository_id' = ?", j.args, ^repository_id),
        select: j.id
      )
      |> Repo.all()

    for job_id <- job_ids do
      Oban.cancel_job(job_id)
    end

    Logger.info("Cancelled #{length(job_ids)} sync jobs for repository #{repository_id}")
    :ok
  end

  @impl Oban.Worker
  def perform(%Oban.Job{args: args}) do
    %{"repository_id" => repository_id} = args
    pusher_id = args["pusher_id"]

    case Repo.get(Jutsu.Repos.Repository, repository_id) do
      nil ->
        Logger.info("Repository #{repository_id} no longer exists, skipping sync")
        :ok

      %{deletion_status: status} when status in ["pending", "deleting"] ->
        Logger.info("Repository #{repository_id} is being deleted, skipping sync")
        :ok

      repository ->
        do_sync(repository, pusher_id)
    end
  end

  defp do_sync(repository, pusher_id) do
    pusher =
      if pusher_id do
        Accounts.get_user!(pusher_id)
      end

    Logger.info("Syncing repository #{repository.url} to database")

    with {:ok, commit_count, parent_count} <- sync_commits_and_parents(repository, pusher),
         {:ok, _} <- sync_bookmarks(repository),
         {:ok, file_count} <- sync_files(repository) do
      Logger.info(
        "Repository sync complete for #{repository.url}: " <>
          "#{commit_count} commits, #{parent_count} parents, #{file_count} files"
      )

      run_gc_auto(repository)

      # Dispatch workflow events for push (default branch only for now,
      # since we don't have the specific pushed ref from the pack protocol)
      try do
        repo_path = Storage.repo_path(repository.url)

        case System.cmd("git", ["symbolic-ref", "HEAD"], cd: repo_path, stderr_to_stdout: true) do
          {ref, 0} ->
            ref = String.trim(ref)

            Jutsu.Actions.EventDispatcher.dispatch_push(
              repository,
              [ref],
              pusher && pusher.id
            )

          _ ->
            Logger.warning("Could not determine default branch for #{repository.url}")
        end
      rescue
        e -> Logger.warning("Failed to dispatch actions for #{repository.url}: #{inspect(e)}")
      end

      :ok
    else
      {:error, reason} ->
        Logger.error("Repository sync failed for #{repository.url}: #{inspect(reason)}")
        {:error, reason}
    end
  end

  # Two-phase sync: insert commits first, then resolve and insert parent relationships.
  # Each phase streams git log independently, keeping memory constant regardless of repo size.
  defp sync_commits_and_parents(repository, pusher) do
    repo_path = Storage.repo_path(repository.url)

    case Storage.list_refs(repository.url) do
      {:ok, refs} when refs != [] ->
        commit_count = sync_commits(repository, pusher, repo_path)
        parent_count = sync_parents(repository, repo_path)
        {:ok, commit_count, parent_count}

      {:ok, []} ->
        {:ok, 0, 0}

      {:error, reason} ->
        {:error, {:list_refs_failed, reason}}
    end
  end

  defp sync_commits(repository, pusher, repo_path) do
    existing_shas = load_existing_shas(repository.id)

    pusher_emails =
      if pusher do
        Accounts.list_verified_emails_for_user(pusher.id)
      else
        []
      end

    now = DateTime.utc_now() |> DateTime.truncate(:second)

    # Phase 1: Stream git log and build row batches (sequential due to email_cache)
    {batches, _cache} =
      stream_git_log(repo_path)
      |> Stream.reject(fn commit -> MapSet.member?(existing_shas, commit.sha) end)
      |> Stream.chunk_every(@batch_size)
      |> Enum.reduce({[], %{}}, fn batch, {acc, email_cache} ->
        {commit_rows, email_cache} =
          Enum.map_reduce(batch, email_cache, fn commit, cache ->
            {author_id, cache} =
              resolve_author_id_cached(commit.author_email, pusher, pusher_emails, cache)

            pushed_by_id = if pusher, do: pusher.id

            committed_at =
              case DateTime.from_iso8601(commit.authored_at) do
                {:ok, dt, _} -> %{dt | microsecond: {elem(dt.microsecond, 0), 6}}
                _ -> DateTime.utc_now()
              end

            row = %{
              sha: commit.sha,
              message: commit.message,
              committed_at: committed_at,
              change_id: nil,
              repository_id: repository.id,
              author_id: author_id,
              author_name: commit.author_name,
              author_email: commit.author_email,
              pushed_by_id: pushed_by_id,
              inserted_at: now,
              updated_at: now
            }

            {row, cache}
          end)

        {[commit_rows | acc], email_cache}
      end)

    # Phase 2: Insert batches concurrently
    total =
      batches
      |> Task.async_stream(
        fn commit_rows ->
          {count, _} = Repo.insert_all(Jutsu.Repos.Commit, commit_rows, on_conflict: :nothing)
          count
        end,
        max_concurrency: @insert_concurrency,
        timeout: 300_000
      )
      |> Enum.reduce(0, fn {:ok, count}, acc ->
        new_total = acc + count

        if rem(new_total, 50_000) < @batch_size do
          Logger.info("Sync progress: #{new_total} commits inserted")
        end

        new_total
      end)

    total
  end

  # Stream git log a second time to resolve parent relationships.
  # Uses on_conflict: :nothing for idempotency — safe to re-run.
  defp sync_parents(repository, repo_path) do
    commits_by_sha = build_commits_by_sha(repository.id)
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    batches =
      stream_git_log(repo_path)
      |> Stream.flat_map(fn commit ->
        Enum.map(commit.parent_shas, fn parent_sha ->
          commit_id = Map.get(commits_by_sha, commit.sha)
          parent_id = Map.get(commits_by_sha, parent_sha)

          if commit_id && parent_id do
            %{commit_id: commit_id, parent_commit_id: parent_id, inserted_at: now, updated_at: now}
          end
        end)
      end)
      |> Stream.reject(&is_nil/1)
      |> Stream.chunk_every(@batch_size)
      |> Enum.to_list()

    batches
    |> Task.async_stream(
      fn batch ->
        {count, _} = Repo.insert_all(Jutsu.Repos.CommitParent, batch, on_conflict: :nothing)
        count
      end,
      max_concurrency: @insert_concurrency,
      timeout: 300_000
    )
    |> Enum.reduce(0, fn {:ok, count}, acc -> acc + count end)
  end

  defp stream_git_log(repo_path) do
    Stream.resource(
      fn ->
        port =
          Port.open(
            {:spawn_executable, System.find_executable("git")},
            [
              :binary,
              :exit_status,
              {:args, ["log", "--all", "--format=#{@commit_log_format}"]},
              {:cd, repo_path},
              :use_stdio,
              :stderr_to_stdout
            ]
          )

        {port, ""}
      end,
      fn
        :done ->
          {:halt, :done}

        {port, buffer} ->
        receive do
          {^port, {:data, data}} ->
            combined = buffer <> data
            lines = String.split(combined, "\n")
            {complete, [rest]} = Enum.split(lines, -1)

            commits =
              complete
              |> Enum.reject(&(&1 == ""))
              |> Enum.map(&parse_commit_line/1)
              |> Enum.reject(&is_nil/1)

            {commits, {port, rest}}

          {^port, {:exit_status, _status}} ->
            commits =
              buffer
              |> String.split("\n", trim: true)
              |> Enum.map(&parse_commit_line/1)
              |> Enum.reject(&is_nil/1)

            {commits, :done}
        after
          3_600_000 ->
            Logger.warning("stream_git_log timed out after 1 hour, halting stream")
            {:halt, {port, buffer}}
        end
      end,
      fn
        :done -> :ok
        {port, _} ->
          try do
            Port.close(port)
          rescue
            ArgumentError -> :ok
          end
      end
    )
  end

  defp parse_commit_line(line) do
    case String.split(line, "|", parts: 6) do
      [sha, parents, message, author_name, author_email, authored_at] ->
        %{
          sha: sha,
          parent_shas: String.split(parents, " ", trim: true),
          message: sanitize_utf8(message),
          author_name: sanitize_utf8(author_name),
          author_email: sanitize_utf8(author_email),
          authored_at: authored_at
        }

      _ ->
        nil
    end
  end

  # Git log output may contain Latin-1 encoded text (old commits, non-UTF8 locales).
  # Try UTF-8 first, fall back to Latin-1 conversion, then replace invalid bytes.
  defp sanitize_utf8(str) do
    if String.valid?(str) do
      str
    else
      case :unicode.characters_to_binary(str, :latin1) do
        result when is_binary(result) -> result
        _ -> String.replace(str, ~r/[^\x00-\x7F]/, "?")
      end
    end
  end

  defp sync_bookmarks(repository) do
    case Storage.list_refs(repository.url) do
      {:ok, refs} ->
        existing = Bookmarks.list_by_repository(repository.id)
        existing_names = MapSet.new(existing, & &1.name)
        ref_names = MapSet.new(refs, & &1.name)

        to_delete = MapSet.difference(existing_names, ref_names)

        for bookmark <- existing, MapSet.member?(to_delete, bookmark.name) do
          Bookmarks.delete(bookmark)
        end

        for ref <- refs do
          head_commit_id = get_commit_id_by_sha(repository.id, ref.sha)

          commit_count =
            case Storage.count_commits(repository.url, ref.name) do
              {:ok, count} -> count
              {:error, _} -> nil
            end

          case Enum.find(existing, &(&1.name == ref.name)) do
            nil ->
              Bookmarks.create(%{
                name: ref.name,
                repository_id: repository.id,
                head_commit_id: head_commit_id,
                commit_count: commit_count
              })

            bookmark ->
              if bookmark.head_commit_id != head_commit_id || bookmark.commit_count != commit_count do
                Bookmarks.update(bookmark, %{head_commit_id: head_commit_id, commit_count: commit_count})
              else
                {:ok, bookmark}
              end
          end
        end

        {:ok, length(refs)}

      {:error, reason} ->
        {:error, {:sync_bookmarks_failed, reason}}
    end
  end

  defp sync_files(repository) do
    case Storage.list_refs(repository.url) do
      {:ok, refs} ->
        existing = Files.list_by_repository(repository.id)
        existing_paths = MapSet.new(existing, & &1.path)

        all_paths =
          refs
          |> Enum.reduce(MapSet.new(), fn ref, acc ->
            case Storage.list_files_at_ref(repository.url, ref.name) do
              {:ok, file_paths} -> MapSet.union(acc, MapSet.new(file_paths))
              {:error, _} -> acc
            end
          end)

        to_create = MapSet.difference(all_paths, existing_paths)

        now = DateTime.utc_now() |> DateTime.truncate(:second)

        count =
          to_create
          |> Enum.map(fn path ->
            %{
              id: Ecto.UUID.generate(),
              path: path,
              repository_id: repository.id,
              inserted_at: now,
              updated_at: now
            }
          end)
          |> Stream.chunk_every(@batch_size)
          |> Enum.reduce(0, fn batch, acc ->
            {count, _} = Repo.insert_all(Jutsu.Repos.File, batch, on_conflict: :nothing)
            acc + count
          end)

        {:ok, count}

      {:error, reason} ->
        {:error, {:list_refs_failed, reason}}
    end
  end

  defp run_gc_auto(repository) do
    path = Storage.repo_path(repository.url)

    case System.cmd("git", ["gc", "--auto"], cd: path, stderr_to_stdout: true) do
      {_, 0} -> :ok
      {out, code} -> Logger.warning("git gc --auto failed for #{repository.url}: exit #{code}: #{out}")
    end
  end

  defp load_existing_shas(repository_id) do
    import Ecto.Query

    from(c in Jutsu.Repos.Commit,
      where: c.repository_id == ^repository_id,
      select: c.sha
    )
    |> Repo.all(timeout: 120_000)
    |> MapSet.new()
  end

  defp build_commits_by_sha(repository_id) do
    import Ecto.Query

    from(c in Jutsu.Repos.Commit,
      where: c.repository_id == ^repository_id,
      select: {c.sha, c.id}
    )
    |> Repo.all(timeout: 120_000)
    |> Map.new()
  end

  defp get_commit_id_by_sha(repository_id, sha) do
    import Ecto.Query

    from(c in Jutsu.Repos.Commit,
      where: c.repository_id == ^repository_id and c.sha == ^sha,
      select: c.id
    )
    |> Repo.one()
  end

  # Returns {author_id, updated_cache} — avoids repeated DB lookups for the same email.
  # Only attributes to the pusher if the commit's author email matches one of
  # their verified emails. Otherwise, looks up the email in the DB.
  defp resolve_author_id_cached(nil, _pusher, _pusher_emails, cache), do: {nil, cache}

  defp resolve_author_id_cached(email, pusher, pusher_emails, cache) do
    case Map.fetch(cache, email) do
      {:ok, id} ->
        {id, cache}

      :error ->
        id =
          cond do
            pusher && email in pusher_emails -> pusher.id
            true ->
              case Accounts.get_user_by_verified_email(email) do
                nil -> nil
                user -> user.id
              end
          end

        {id, Map.put(cache, email, id)}
    end
  end
end
