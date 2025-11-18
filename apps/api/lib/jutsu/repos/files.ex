defmodule Jutsu.Repos.Files do
  @moduledoc """
  Context for managing files in repositories.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{Repository, File}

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
  """
  def list_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    repo_scope_q = repo_accessible_query(user, repository_id)

    base =
      if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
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

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from f in base, where: f.inserted_at > ^dt or (f.inserted_at == ^dt and f.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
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
    |> File.changeset(attrs)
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
