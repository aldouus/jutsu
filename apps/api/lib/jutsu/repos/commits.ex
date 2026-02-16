defmodule Jutsu.Repos.Commits do
  @moduledoc """
  Context for managing commits and related resources.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{Bookmark, Commit, CommitParent, CommitFile, RepoAccess}

  @doc """
  Returns all commits for a repository (no pagination).
  """
  def list_by_repository(repository_id) do
    from(c in Commit, where: c.repository_id == ^repository_id)
    |> Repo.all()
  end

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
        order_by: [desc: c.committed_at, desc: c.inserted_at, desc: c.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from c in base, where: c.inserted_at < ^dt or (c.inserted_at == ^dt and c.id < ^id)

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
  Returns commits visible to a user for a repository.
  """
  def list_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))
    bookmark_id = Map.get(opts, "bookmark_id")

    repo_scope_q = RepoAccess.accessible_query(user, repository_id)

    base =
      if RepoAccess.is_admin?(user) do
        from c in Commit,
          where: c.repository_id == ^repository_id,
          preload: [:author],
          order_by: [desc: c.committed_at, desc: c.inserted_at, desc: c.id],
          limit: ^(limit + 1)
      else
        from c in Commit,
          where: c.repository_id == ^repository_id and exists(subquery(repo_scope_q)),
          preload: [:author],
          order_by: [desc: c.committed_at, desc: c.inserted_at, desc: c.id],
          limit: ^(limit + 1)
      end

    base =
      if bookmark_id do
        # Walk the first-parent chain from the bookmark's head commit, limited to
        # the page size. This avoids traversing the full commit DAG (which would
        # be 1M+ nodes for large repos like the Linux kernel).
        ancestor_ids = depth_limited_ancestor_ids(bookmark_id, limit + 1)

        from c in base, where: c.id in ^ancestor_ids
      else
        base
      end

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from c in base, where: c.inserted_at < ^dt or (c.inserted_at == ^dt and c.id < ^id)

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
  def get!(id), do: Repo.get!(Commit, id) |> Repo.preload(:author)

  @doc """
  Gets a commit by either its database ID (UUID) or change_id.
  Tries UUID first, falls back to change_id lookup.

  Raises `Ecto.NoResultsError` if not found by either method.
  """
  def get_by_id_or_change_id!(id_or_change_id) do
    case Ecto.UUID.cast(id_or_change_id) do
      {:ok, uuid} ->
        case Repo.get(Commit, uuid) do
          nil -> Repo.get_by!(Commit, change_id: id_or_change_id) |> Repo.preload(:author)
          commit -> commit |> Repo.preload(:author)
        end

      :error ->
        Repo.get_by!(Commit, change_id: id_or_change_id) |> Repo.preload(:author)
    end
  end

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
  Accepts either the commit's database ID (UUID) or change_id.
  """
  def list_files_visible_to_user(user, id_or_change_id) do
    commit = get_by_id_or_change_id!(id_or_change_id)
    repo_scope_q = RepoAccess.accessible_query(user, commit.repository_id)

    if RepoAccess.is_admin?(user) do
      list_files_by_commit(commit.id)
    else
      if Repo.exists?(repo_scope_q) do
        list_files_by_commit(commit.id)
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

  # Walk the first-parent chain from a bookmark's head commit, returning at most
  # `max_depth` commit IDs. Uses a depth-limited recursive CTE with LATERAL join
  # to follow only the first parent at each step, producing linear history that
  # matches `git log --first-parent`. Completes in O(max_depth) regardless of
  # total commit count.
  defp depth_limited_ancestor_ids(bookmark_id, max_depth) do
    {:ok, uuid} = Ecto.UUID.dump(bookmark_id)

    %{rows: rows} =
      Repo.query!(
        """
        WITH RECURSIVE ancestors AS (
          SELECT b.head_commit_id AS id, 1 AS depth
          FROM bookmarks b
          WHERE b.id = $1
          UNION ALL
          SELECT cp.parent_commit_id, a.depth + 1
          FROM ancestors a
          JOIN LATERAL (
            SELECT cp2.parent_commit_id
            FROM commit_parents cp2
            WHERE cp2.commit_id = a.id
            ORDER BY cp2.inserted_at ASC
            LIMIT 1
          ) cp ON true
          WHERE a.depth < $2
        )
        SELECT id FROM ancestors
        """,
        [uuid, max_depth]
      )

    Enum.map(rows, fn [id] -> Ecto.UUID.load!(id) end)
  end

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
end
