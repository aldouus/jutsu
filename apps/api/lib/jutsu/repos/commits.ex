defmodule Jutsu.Repos.Commits do
  @moduledoc """
  Context for managing commits and related resources.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{Repository, Commit, CommitParent, CommitFile}

  @doc """
  Returns the list of commits for a repository with pagination.
  """
  def list_by_repository_paginated(repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from c in Commit,
        where: c.repository_id == ^repository_id,
        order_by: [asc: c.inserted_at, asc: c.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from c in base, where: c.inserted_at > ^dt or (c.inserted_at == ^dt and c.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)

    if length(entries) > limit do
      trimmed = Enum.take(entries, limit)
      last = List.last(trimmed)

      %{
        entries: trimmed,
        next_cursor:
          Jutsu.Pagination.encode_cursor(%{
            "inserted_at" => DateTime.to_iso8601(last.inserted_at),
            "id" => last.id
          })
      }
    else
      %{entries: entries, next_cursor: nil}
    end
  end

  @doc """
  Returns commits for a public repository by reading directly from jj.
  Returns empty list if repository is not public.
  """
  def list_for_public_repository(repository_id) do
    case get_public_repo_url(repository_id) do
      nil -> []
      url -> list_commits_from_git(url, repository_id)
    end
  end

  defp get_public_repo_url(repository_id) do
    Repo.one(
      from r in Repository,
        where: r.id == ^repository_id and r.visibility == ^:public,
        select: r.url
    )
  end

  defp list_commits_from_git(url, repository_id) do
    repo_path = ensure_jj_initialized(url)
    branch = get_default_branch(repo_path)

    # Use jj log with proper template
    template = ~S[separate("\t", change_id, commit_id, description.first_line(), committer.timestamp())]

    case System.cmd(
           "jj",
           ["log", "--no-pager", "--no-graph", "-r", branch, "-T", template],
           cd: repo_path,
           stderr_to_stdout: true,
           env: [{"JJ_CONFIG", "/dev/null"}]
         ) do
      {output, 0} ->
        parse_jj_log_output(output, repository_id)

      {err, code} ->
        require Logger
        Logger.warning("jj log failed (#{code}): #{err}")
        []
    end
  end

  @doc """
  Ensures jj is initialized on the repository. Called automatically by other functions.
  """
  def ensure_jj_initialized(url) do
    alias Jutsu.Git.Storage
    repo_path = Storage.repo_path(url)
    jj_path = Path.join(repo_path, ".jj")

    unless File.exists?(jj_path) do
      # Initialize jj colocated with the bare git repo
      System.cmd("jj", ["git", "init", "--colocate"],
        cd: repo_path,
        stderr_to_stdout: true,
        env: [{"JJ_CONFIG", "/dev/null"}]
      )
    end

    # Import any new git refs
    System.cmd("jj", ["git", "import"],
      cd: repo_path,
      stderr_to_stdout: true,
      env: [{"JJ_CONFIG", "/dev/null"}]
    )

    repo_path
  end

  defp get_default_branch(repo_path) do
    case System.cmd("git", ["rev-parse", "--verify", "refs/heads/main"],
           cd: repo_path,
           stderr_to_stdout: true
         ) do
      {_, 0} -> "main"
      _ ->
        case System.cmd("git", ["rev-parse", "--verify", "refs/heads/master"],
               cd: repo_path,
               stderr_to_stdout: true
             ) do
          {_, 0} -> "master"
          _ -> "HEAD"
        end
    end
  end

  defp parse_jj_log_output(output, repository_id) do
    output
    |> String.trim()
    |> String.split("\n", trim: true)
    |> Enum.map(fn line ->
      case String.split(line, "\t", parts: 4) do
        [change_id, sha, message, timestamp] ->
          committed_at = parse_jj_timestamp(timestamp)

          %Commit{
            id: nil,
            change_id: String.trim(change_id),
            sha: String.trim(sha),
            message: String.trim(message),
            committed_at: committed_at,
            repository_id: repository_id,
            author_id: nil
          }

        _ ->
          nil
      end
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp parse_jj_timestamp(timestamp_str) do
    ts = String.trim(timestamp_str)

    case DateTime.from_iso8601(ts) do
      {:ok, dt, _} -> dt
      _ ->
        # Try parsing jj's format: "2025-12-27 10:44:52.000 +01:00"
        case Regex.run(~r/(\d{4}-\d{2}-\d{2}) (\d{2}:\d{2}:\d{2})/, ts) do
          [_, date, time] ->
            case DateTime.from_iso8601("#{date}T#{time}Z") do
              {:ok, dt, _} -> dt
              _ -> DateTime.utc_now()
            end
          _ -> DateTime.utc_now()
        end
    end
  end

  @doc """
  Gets a single commit by jj change_id from the repository.
  Returns nil if not found or repository is not public.
  """
  def get_for_public_repository(repository_id, change_id) do
    case get_public_repo_url(repository_id) do
      nil -> nil
      url -> get_commit_from_jj(url, repository_id, change_id)
    end
  end

  defp get_commit_from_jj(url, repository_id, change_id) do
    repo_path = ensure_jj_initialized(url)

    # Use jj show to get commit info
    template = ~S[separate("\t", change_id, commit_id, description, committer.timestamp())]

    case System.cmd(
           "jj",
           ["log", "--no-pager", "--no-graph", "-r", change_id, "-T", template],
           cd: repo_path,
           stderr_to_stdout: true,
           env: [{"JJ_CONFIG", "/dev/null"}]
         ) do
      {output, 0} ->
        output
        |> String.trim()
        |> String.split("\n", trim: true)
        |> List.first()
        |> parse_single_jj_commit(repository_id)

      {_err, _code} ->
        nil
    end
  end

  defp parse_single_jj_commit(nil, _repository_id), do: nil

  defp parse_single_jj_commit(line, repository_id) do
    case String.split(line, "\t", parts: 4) do
      [change_id, sha, message, timestamp] ->
        %Commit{
          id: nil,
          change_id: String.trim(change_id),
          sha: String.trim(sha),
          message: String.trim(message),
          committed_at: parse_jj_timestamp(timestamp),
          repository_id: repository_id,
          author_id: nil
        }

      _ ->
        nil
    end
  end

  @doc """
  Gets the list of files changed in a commit.
  """
  def list_files_for_commit(url, change_id) do
    repo_path = ensure_jj_initialized(url)

    case System.cmd(
           "jj",
           ["diff", "--no-pager", "-r", change_id, "--summary"],
           cd: repo_path,
           stderr_to_stdout: true,
           env: [{"JJ_CONFIG", "/dev/null"}]
         ) do
      {output, 0} ->
        parse_jj_diff_summary(output)

      {_err, _code} ->
        []
    end
  end

  defp parse_jj_diff_summary(output) do
    output
    |> String.trim()
    |> String.split("\n", trim: true)
    |> Enum.map(fn line ->
      case Regex.run(~r/^([AMD])\s+(.+)$/, line) do
        [_, status, path] ->
          %{
            path: String.trim(path),
            status: parse_jj_status(status)
          }
        _ ->
          nil
      end
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp parse_jj_status("A"), do: "added"
  defp parse_jj_status("M"), do: "modified"
  defp parse_jj_status("D"), do: "deleted"
  defp parse_jj_status(_), do: "modified"

  @doc """
  Returns commits visible to a user for a repository.
  """
  def list_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    repo_scope_q = repo_accessible_query(user, repository_id)

    base =
      if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
        from c in Commit,
          where: c.repository_id == ^repository_id,
          order_by: [asc: c.inserted_at, asc: c.id],
          limit: ^(limit + 1)
      else
        from c in Commit,
          where: c.repository_id == ^repository_id and exists(subquery(repo_scope_q)),
          order_by: [asc: c.inserted_at, asc: c.id],
          limit: ^(limit + 1)
      end

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from c in base, where: c.inserted_at > ^dt or (c.inserted_at == ^dt and c.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
  end

  @doc """
  Gets a single commit.

  Raises `Ecto.NoResultsError` if the Commit does not exist.
  """
  def get!(id), do: Repo.get!(Commit, id)

  @doc """
  Gets a commit by its Jujutsu change ID.

  Returns `{:ok, commit}` or `{:error, :not_found}`.
  """
  def get_by_change_id(change_id) do
    case Repo.get_by(Commit, change_id: change_id) do
      nil -> {:error, :not_found}
      commit -> {:ok, commit}
    end
  end

  @doc """
  Gets a commit by its Jujutsu change ID.

  Raises `Ecto.NoResultsError` if no commit with that change_id exists.
  """
  def get_by_change_id!(change_id) do
    Repo.get_by!(Commit, change_id: change_id)
  end

  @doc """
  Creates a commit.
  """
  def create(attrs \\ %{}) do
    %Commit{}
    |> Commit.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a commit.
  """
  def update(%Commit{} = commit, attrs) do
    commit
    |> Commit.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a commit.
  """
  def delete(%Commit{} = commit) do
    Repo.delete(commit)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking commit changes.
  """
  def change(%Commit{} = commit, attrs \\ %{}) do
    Commit.changeset(commit, attrs)
  end

  # Commit Parents

  @doc """
  Returns the list of commit_parents.
  """
  def list_parents do
    Repo.all(CommitParent)
  end

  @doc """
  Gets a single commit_parent.

  Raises `Ecto.NoResultsError` if the Commit parent does not exist.
  """
  def get_parent!(id), do: Repo.get!(CommitParent, id)

  @doc """
  Creates a commit_parent.
  """
  def create_parent(attrs \\ %{}) do
    %CommitParent{}
    |> CommitParent.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a commit_parent.
  """
  def update_parent(%CommitParent{} = commit_parent, attrs) do
    commit_parent
    |> CommitParent.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a commit_parent.
  """
  def delete_parent(%CommitParent{} = commit_parent) do
    Repo.delete(commit_parent)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking commit_parent changes.
  """
  def change_parent(%CommitParent{} = commit_parent, attrs \\ %{}) do
    CommitParent.changeset(commit_parent, attrs)
  end

  # Commit Files

  @doc """
  Returns the list of commit_files.
  """
  def list_files do
    Repo.all(CommitFile)
  end

  @doc """
  Returns the list of commit_files for a specific commit with file details preloaded.
  """
  def list_files_by_commit(commit_id) do
    from(cf in CommitFile,
      where: cf.commit_id == ^commit_id,
      preload: [:file],
      order_by: [asc: cf.inserted_at]
    )
    |> Repo.all()
  end

  @doc """
  Returns commit files visible to a user for a specific commit.
  Checks that the user has access to the repository containing the commit.
  """
  def list_files_visible_to_user(user, commit_id) do
    commit = get!(commit_id)
    repo_scope_q = repo_accessible_query(user, commit.repository_id)

    if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
      list_files_by_commit(commit_id)
    else
      if Repo.exists?(repo_scope_q) do
        list_files_by_commit(commit_id)
      else
        []
      end
    end
  end

  @doc """
  Gets a single commit_file with file details preloaded.
  """
  def get_file_with_details!(id) do
    CommitFile
    |> Repo.get!(id)
    |> Repo.preload([:file])
  end

  @doc """
  Gets a single commit_file.

  Raises `Ecto.NoResultsError` if the Commit file does not exist.
  """
  def get_file!(id), do: Repo.get!(CommitFile, id)

  @doc """
  Creates a commit_file.
  """
  def create_file(attrs \\ %{}) do
    %CommitFile{}
    |> CommitFile.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a commit_file.
  """
  def update_file(%CommitFile{} = commit_file, attrs) do
    commit_file
    |> CommitFile.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a commit_file.
  """
  def delete_file(%CommitFile{} = commit_file) do
    Repo.delete(commit_file)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking commit_file changes.
  """
  def change_file(%CommitFile{} = commit_file, attrs \\ %{}) do
    CommitFile.changeset(commit_file, attrs)
  end

  # Private helpers

  defp return_page(entries, limit) do
    if length(entries) > limit do
      trimmed = Enum.take(entries, limit)
      last = List.last(trimmed)

      %{
        entries: trimmed,
        next_cursor:
          Jutsu.Pagination.encode_cursor(%{
            "inserted_at" => DateTime.to_iso8601(last.inserted_at),
            "id" => last.id
          })
      }
    else
      %{entries: entries, next_cursor: nil}
    end
  end

  defp repo_accessible_query(user, repository_id) do
    ur_exists =
      from ur in Jutsu.RBAC.UserRole,
        where:
          ur.user_id == ^user.id and ur.scope_type == "repo" and ur.scope_id == ^repository_id,
        select: 1

    rc_exists =
      from rc in Jutsu.Repos.RepositoryCollaborator,
        where:
          rc.subject_type == "user" and rc.subject_id == ^user.id and
            rc.repository_id == ^repository_id,
        select: 1

    from r in Repository,
      as: :repo,
      where:
        r.id == ^repository_id and
          (r.visibility == ^:public or exists(subquery(ur_exists)) or exists(subquery(rc_exists))),
      select: 1
  end
end
