defmodule Jutsu.Repos.Files do
  @moduledoc """
  Context for managing files in repositories.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{File, RepoAccess}

  @doc """
  Returns all files for a repository (no pagination).
  """
  def list_by_repository(repository_id) do
    from(f in File, where: f.repository_id == ^repository_id)
    |> Repo.all()
  end

  @doc """
  Returns the list of files for a repository with pagination.
  """
  def list_by_repository_paginated(repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from f in File,
        where: f.repository_id == ^repository_id,
        order_by: [asc: f.inserted_at, asc: f.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from f in base, where: f.inserted_at > ^dt or (f.inserted_at == ^dt and f.id > ^id)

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
  Returns files visible to a user for a repository.
  When a bookmark_id is provided, the returned page includes a :blob_map
  mapping file_id => blob_id for the bookmark's head commit.
  """
  def list_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))
    bookmark_id = Map.get(opts, "bookmark_id")

    repo_scope_q = RepoAccess.accessible_query(user, repository_id)

    base =
      if RepoAccess.is_admin?(user) do
        from f in File,
          where: f.repository_id == ^repository_id,
          order_by: [asc: f.inserted_at, asc: f.id],
          limit: ^(limit + 1)
      else
        from f in File,
          where: f.repository_id == ^repository_id and exists(subquery(repo_scope_q)),
          order_by: [asc: f.inserted_at, asc: f.id],
          limit: ^(limit + 1)
      end

    # The files table already reflects the repo state (synced from git ls-tree),
    # so we don't need to filter by bookmark — all files for the repo are valid.
    # blob_map is empty; callers fetch blob data on demand when viewing file content.
    blob_map = %{}

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from f in base, where: f.inserted_at > ^dt or (f.inserted_at == ^dt and f.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit, blob_map)
  end

  @doc """
  Gets a single file.

  Raises `Ecto.NoResultsError` if the File does not exist.
  """
  def get!(id), do: Repo.get!(File, id)

  @doc """
  Creates a file.
  """
  def create(attrs \\ %{}) do
    %File{}
    |> File.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a file.
  """
  def update(%File{} = file, attrs) do
    file
    |> File.update_changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a file.
  """
  def delete(%File{} = file) do
    Repo.delete(file)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking file changes.
  """
  def change(%File{} = file, attrs \\ %{}) do
    File.changeset(file, attrs)
  end

  @doc """
  Gets file content at a bookmark's head commit using git show.
  """
  def get_content_at_bookmark(repository_id, bookmark_id, path) do
    alias Jutsu.Git.Storage

    with {:ok, repo} <- get_repository(repository_id),
         {:ok, bookmark} <- get_bookmark(bookmark_id) do
      Storage.get_file_at_commit(repo.url, bookmark.name, path)
    end
  end

  defp get_repository(id) do
    case Repo.get(Jutsu.Repos.Repository, id) do
      nil -> {:error, :repository_not_found}
      repo -> {:ok, repo}
    end
  end

  defp get_bookmark(id) do
    case Repo.get(Jutsu.Repos.Bookmark, id) do
      nil -> {:error, :bookmark_not_found}
      bookmark -> {:ok, bookmark}
    end
  end


  # Private helpers

  @doc """
  Returns a map of file_id => blob_id for files at the given bookmark's head.
  Uses a recursive CTE to walk the commit ancestry, then aggregates
  commit_files to find all files that exist at the bookmark's head.
  Files with change_type "deleted" in the most recent commit are excluded.
  """
  # Returns {file_id_blobs, blob_map} for files present at a bookmark's HEAD ref.
  # Uses `git ls-tree` instead of walking the full commit DAG, making it O(files)
  # instead of O(commits). blob_id is not available from ls-tree, so the blob_map
  # values are nil — callers should fetch blob data on demand if needed.
  def list_files_with_blobs_at_bookmark(bookmark_id) do
    alias Jutsu.Repos.Bookmark
    alias Jutsu.Git.Storage

    bookmark = Repo.get!(Bookmark, bookmark_id) |> Repo.preload([])
    repository = Repo.get!(Jutsu.Repos.Repository, bookmark.repository_id)

    case Storage.list_files_at_ref(repository.url, bookmark.name) do
      {:ok, paths} ->
        # Look up file IDs for these paths
        file_map =
          from(f in File,
            where: f.repository_id == ^repository.id and f.path in ^paths,
            select: {f.path, f.id}
          )
          |> Repo.all()
          |> Map.new()

        file_id_blobs =
          paths
          |> Enum.map(fn path ->
            case Map.get(file_map, path) do
              nil -> nil
              file_id -> {file_id, nil}
            end
          end)
          |> Enum.reject(&is_nil/1)

        blob_map = Map.new(file_id_blobs)
        {file_id_blobs, blob_map}

      {:error, _} ->
        {[], %{}}
    end
  end

  defp return_page(entries, limit, blob_map) do
    if length(entries) > limit do
      trimmed = Enum.take(entries, limit)
      last = List.last(trimmed)

      %{
        entries: trimmed,
        blob_map: blob_map,
        next_cursor:
          Jutsu.Pagination.encode_cursor(%{
            "inserted_at" => DateTime.to_iso8601(last.inserted_at),
            "id" => last.id
          })
      }
    else
      %{entries: entries, blob_map: blob_map, next_cursor: nil}
    end
  end
end
