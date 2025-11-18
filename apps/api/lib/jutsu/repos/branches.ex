defmodule Jutsu.Repos.Branches do
  @moduledoc """
  Context for managing branches.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{Repository, Branch}

  @doc """
  Returns the list of branches for a repository with pagination.
  """
  def list_by_repository_paginated(repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from b in Branch,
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
  Returns branches visible to a user for a repository.
  """
  def list_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    repo_scope_q = repo_accessible_query(user, repository_id)

    base =
      if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
        from b in Branch,
          where: b.repository_id == ^repository_id,
          order_by: [asc: b.inserted_at, asc: b.id],
          limit: ^(limit + 1)
      else
        from b in Branch,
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
  Gets a single branch.

  Raises `Ecto.NoResultsError` if the Branch does not exist.
  """
  def get!(id), do: Repo.get!(Branch, id)

  @doc """
  Creates a branch.
  """
  def create(attrs \\ %{}) do
    %Branch{}
    |> Branch.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a branch.
  """
  def update(%Branch{} = branch, attrs) do
    branch
    |> Branch.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a branch.
  """
  def delete(%Branch{} = branch) do
    Repo.delete(branch)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking branch changes.
  """
  def change(%Branch{} = branch, attrs \\ %{}) do
    Branch.changeset(branch, attrs)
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
