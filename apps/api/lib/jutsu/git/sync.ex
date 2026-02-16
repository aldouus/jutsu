defmodule Jutsu.Git.Sync do
  @moduledoc """
  Synchronizes git repository state to the database after push operations.
  """

  alias Jutsu.Git.Storage
  alias Jutsu.Repos.{Bookmarks, Commits, Files}
  alias Jutsu.Accounts
  alias Jutsu.Repo

  require Logger

  @doc """
  Syncs all refs, commits, and files from a git repository to the database.
  Called after a successful push operation.
  """
  def sync_repository(repository, pusher \\ nil) do
    Logger.info("Syncing repository #{repository.url} to database")

    with {:ok, _} <- sync_commits(repository, pusher),
         {:ok, _} <- sync_commit_parents(repository),
         {:ok, _} <- sync_bookmarks(repository),
         {:ok, _} <- sync_files(repository),
         {:ok, _} <- sync_commit_files(repository) do
      Logger.info("Repository sync complete for #{repository.url}")
      :ok
    else
      {:error, reason} ->
        Logger.error("Repository sync failed for #{repository.url}: #{inspect(reason)}")
        {:error, reason}
    end
  end

  @doc """
  Syncs bookmarks (branches) from git refs to the database.
  """
  def sync_bookmarks(repository) do
    case Storage.list_refs(repository.url) do
      {:ok, refs} ->
        existing = Bookmarks.list_by_repository(repository.id)
        existing_names = MapSet.new(existing, & &1.name)
        ref_names = MapSet.new(refs, & &1.name)

        # Delete bookmarks that no longer exist in git
        to_delete = MapSet.difference(existing_names, ref_names)

        for bookmark <- existing, MapSet.member?(to_delete, bookmark.name) do
          Bookmarks.delete(bookmark)
        end

        # Create or update bookmarks
        for ref <- refs do
          case Enum.find(existing, &(&1.name == ref.name)) do
            nil ->
              # Find commit by sha to get head_commit_id
              head_commit_id = get_commit_id_by_sha(repository.id, ref.sha)

              Bookmarks.create(%{
                name: ref.name,
                repository_id: repository.id,
                head_commit_id: head_commit_id
              })

            bookmark ->
              head_commit_id = get_commit_id_by_sha(repository.id, ref.sha)

              if bookmark.head_commit_id != head_commit_id do
                Bookmarks.update(bookmark, %{head_commit_id: head_commit_id})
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

  @doc """
  Syncs commits from git to the database.
  Syncs commits from all refs to ensure all branches have their commits in the database.
  """
  def sync_commits(repository, pusher \\ nil) do
    pusher_emails =
      if pusher do
        Accounts.list_verified_emails_for_user(pusher.id)
      else
        []
      end

    case Storage.list_refs(repository.url) do
      {:ok, refs} ->
        existing = Commits.list_by_repository(repository.id)
        existing_by_sha = Map.new(existing, &{&1.sha, &1})

        total_created =
          refs
          |> Enum.reduce(0, fn ref, acc ->
            case sync_commits_for_ref(repository, ref.name, existing_by_sha, pusher, pusher_emails) do
              {:ok, count} -> acc + count
              {:error, _} -> acc
            end
          end)

        {:ok, total_created}

      {:error, reason} ->
        {:error, {:list_refs_failed, reason}}
    end
  end

  defp sync_commits_for_ref(repository, ref, existing_by_sha, pusher, pusher_emails) do
    case Storage.list_commits_for_ref(repository.url, ref) do
      {:ok, commits} ->

        for commit <- commits do
          committed_at =
            case DateTime.from_iso8601(commit.authored_at) do
              {:ok, dt, _} -> dt
              _ -> DateTime.utc_now()
            end

          author_id = resolve_author_id(commit.author_email, pusher, pusher_emails)
          pushed_by_id = if pusher, do: pusher.id, else: nil

          case Map.get(existing_by_sha, commit.sha) do
            nil ->
              Commits.create(%{
                sha: commit.sha,
                message: commit.message,
                committed_at: committed_at,
                change_id: commit.change_id,
                repository_id: repository.id,
                author_id: author_id,
                author_name: commit.author_name,
                author_email: commit.author_email,
                pushed_by_id: pushed_by_id
              })

            existing_commit ->
              updates =
                %{}
                |> maybe_put(:author_id, existing_commit.author_id, author_id)
                |> maybe_put(:author_name, existing_commit.author_name, commit.author_name)
                |> maybe_put(:author_email, existing_commit.author_email, commit.author_email)
                |> maybe_put(:pushed_by_id, existing_commit.pushed_by_id, pushed_by_id)

              if map_size(updates) > 0 do
                Commits.update(existing_commit, updates)
              end
          end
        end

        new_count = Enum.count(commits, fn c -> not Map.has_key?(existing_by_sha, c.sha) end)
        {:ok, new_count}

      {:error, reason} ->
        {:error, {:sync_commits_failed, reason}}
    end
  end

  @doc """
  Syncs commit parent relationships from git to the database.
  """
  def sync_commit_parents(repository) do
    case Storage.list_refs(repository.url) do
      {:ok, refs} ->
        commits_by_sha = build_commits_by_sha(repository.id)
        existing_parents = list_existing_parent_pairs(repository.id)

        total_created =
          refs
          |> Enum.reduce(0, fn ref, acc ->
            case Storage.list_commits_for_ref(repository.url, ref.name) do
              {:ok, commits} ->
                created =
                  for commit <- commits,
                      parent_sha <- commit.parent_shas,
                      commit_id = Map.get(commits_by_sha, commit.sha),
                      parent_id = Map.get(commits_by_sha, parent_sha),
                      commit_id != nil and parent_id != nil,
                      not MapSet.member?(existing_parents, {commit_id, parent_id}) do
                    case Commits.create_parent(%{
                           commit_id: commit_id,
                           parent_commit_id: parent_id
                         }) do
                      {:ok, _} -> 1
                      {:error, _} -> 0
                    end
                  end

                acc + Enum.sum(created)

              {:error, _} ->
                acc
            end
          end)

        {:ok, total_created}

      {:error, reason} ->
        {:error, {:sync_commit_parents_failed, reason}}
    end
  end

  defp build_commits_by_sha(repository_id) do
    Commits.list_by_repository(repository_id)
    |> Map.new(&{&1.sha, &1.id})
  end

  defp list_existing_parent_pairs(repository_id) do
    import Ecto.Query

    query =
      from cp in Jutsu.Repos.CommitParent,
        join: c in Jutsu.Repos.Commit,
        on: c.id == cp.commit_id,
        where: c.repository_id == ^repository_id,
        select: {cp.commit_id, cp.parent_commit_id}

    Repo.all(query)
    |> MapSet.new()
  end

  @doc """
  Syncs files from git to the database.
  Syncs files from all refs to ensure all branches have their files in the database.
  """
  def sync_files(repository) do
    case Storage.list_refs(repository.url) do
      {:ok, refs} ->
        existing = Files.list_by_repository(repository.id)
        existing_paths = MapSet.new(existing, & &1.path)

        # Collect all file paths from all refs
        all_paths =
          refs
          |> Enum.reduce(MapSet.new(), fn ref, acc ->
            case Storage.list_files_at_ref(repository.url, ref.name) do
              {:ok, file_paths} -> MapSet.union(acc, MapSet.new(file_paths))
              {:error, _} -> acc
            end
          end)

        # Create new files that don't exist
        to_create = MapSet.difference(all_paths, existing_paths)

        for path <- to_create do
          Files.create(%{
            path: path,
            repository_id: repository.id
          })
        end

        {:ok, MapSet.size(to_create)}

      {:error, reason} ->
        {:error, {:list_refs_failed, reason}}
    end
  end

  defp get_commit_id_by_sha(repository_id, sha) do
    import Ecto.Query

    query =
      from c in Jutsu.Repos.Commit,
        where: c.repository_id == ^repository_id and c.sha == ^sha,
        select: c.id

    Repo.one(query)
  end

  defp resolve_author_id(_email, %{id: pusher_id}, _pusher_emails), do: pusher_id

  defp resolve_author_id(nil, nil, _), do: nil

  defp resolve_author_id(email, nil, _) do
    case Accounts.get_user_by_verified_email(email) do
      nil -> nil
      user -> user.id
    end
  end

  defp maybe_put(map, _key, existing, _new) when not is_nil(existing), do: map
  defp maybe_put(map, _key, _existing, nil), do: map
  defp maybe_put(map, key, _existing, new), do: Map.put(map, key, new)

  @doc """
  Syncs commit files (which files changed in each commit) from git to the database.
  """
  def sync_commit_files(repository) do
    commits = Commits.list_by_repository(repository.id)
    files_by_path = build_files_by_path(repository.id)

    results =
      for commit <- commits do
        sync_commit_files_for_commit(repository, commit, files_by_path)
      end

    total_created = Enum.sum(for {:ok, n} <- results, do: n)
    {:ok, total_created}
  end

  defp sync_commit_files_for_commit(repository, commit, files_by_path) do
    existing_commit_files = Commits.list_files_by_commit(commit.id)
    existing_file_ids = MapSet.new(existing_commit_files, & &1.file_id)

    case Storage.list_changed_files(repository.url, commit.sha) do
      {:ok, changed_files} ->
        created =
          for %{path: path, status: status} <- changed_files,
              file_id = Map.get(files_by_path, path),
              file_id != nil,
              not MapSet.member?(existing_file_ids, file_id) do
            case Commits.create_file(%{
                   commit_id: commit.id,
                   file_id: file_id,
                   change_type: status
                 }) do
              {:ok, _} -> 1
              {:error, _} -> 0
            end
          end

        {:ok, Enum.sum(created)}

      {:error, _reason} ->
        {:ok, 0}
    end
  end

  defp build_files_by_path(repository_id) do
    Files.list_by_repository(repository_id)
    |> Map.new(&{&1.path, &1.id})
  end
end
