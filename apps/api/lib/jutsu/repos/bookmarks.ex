defmodule Jutsu.Repos.Bookmarks do
  @moduledoc """
  Context for managing bookmarks (JJ terminology for git branches).
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{Bookmark, RepoAccess}

  @doc """
  Returns all bookmarks.
  """
  def list do
    Repo.all(Bookmark)
  end

  @doc """
  Returns all bookmarks for a repository (no pagination).
  """
  def list_by_repository(repository_id) do
    from(b in Bookmark, where: b.repository_id == ^repository_id)
    |> Repo.all()
  end

  @doc """
  Returns the list of bookmarks for a repository with pagination.
  """
  def list_by_repository_paginated(repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from b in Bookmark,
        where: b.repository_id == ^repository_id,
        order_by: [asc: b.inserted_at, asc: b.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from b in base, where: b.inserted_at > ^dt or (b.inserted_at == ^dt and b.id > ^id)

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
  Returns bookmarks visible to a user for a repository.
  """
  def list_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    repo_scope_q = RepoAccess.accessible_query(user, repository_id)

    base =
      if RepoAccess.is_admin?(user) do
        from b in Bookmark,
          where: b.repository_id == ^repository_id,
          order_by: [asc: b.inserted_at, asc: b.id],
          limit: ^(limit + 1)
      else
        from b in Bookmark,
          where: b.repository_id == ^repository_id and exists(subquery(repo_scope_q)),
          order_by: [asc: b.inserted_at, asc: b.id],
          limit: ^(limit + 1)
      end

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from b in base, where: b.inserted_at > ^dt or (b.inserted_at == ^dt and b.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
  end

  @doc """
  Gets a single bookmark.

  Raises `Ecto.NoResultsError` if the Bookmark does not exist.
  """
  def get!(id), do: Repo.get!(Bookmark, id)

  @doc """
  Creates a bookmark.
  """
  def create(attrs \\ %{}) do
    %Bookmark{}
    |> Bookmark.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a bookmark.
  """
  def update(%Bookmark{} = bookmark, attrs) do
    bookmark
    |> Bookmark.update_changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a bookmark.
  """
  def delete(%Bookmark{} = bookmark) do
    Repo.delete(bookmark)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking bookmark changes.
  """
  def change(%Bookmark{} = bookmark, attrs \\ %{}) do
    Bookmark.changeset(bookmark, attrs)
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
end
