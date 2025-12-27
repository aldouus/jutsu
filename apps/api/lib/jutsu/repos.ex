defmodule Jutsu.Repos do
  @moduledoc """
  The Repos context for repository and collaborator operations.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{Repository, RepositoryCollaborator}

  # Repository operations

  @doc """
  Returns the list of repositories.
  """
  def list_repositories do
    Repo.all(Repository)
  end

  @doc """
  Returns repositories visible to a user with pagination.
  """
  def list_repositories_visible_to_user(user, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
      base =
        from r in Repository,
          order_by: [asc: r.inserted_at, asc: r.id],
          limit: ^(limit + 1)

      q =
        case cursor do
          %{"inserted_at" => iat, "id" => id} ->
            {:ok, dt, _} = DateTime.from_iso8601(iat)
            from r in base, where: r.inserted_at > ^dt or (r.inserted_at == ^dt and r.id > ^id)

          _ ->
            base
        end

      entries = Repo.all(q)

      return_page(entries, limit)
    else
      ur_exists =
        from ur in Jutsu.RBAC.UserRole,
          where:
            ur.user_id == ^user.id and ur.scope_type == "repo" and
              ur.scope_id == parent_as(:repo).id,
          select: 1

      rc_exists =
        from rc in RepositoryCollaborator,
          where:
            rc.subject_type == "user" and rc.subject_id == ^user.id and
              rc.repository_id == parent_as(:repo).id,
          select: 1

      base =
        from r in Repository,
          as: :repo,
          where:
            r.visibility == ^:public or exists(subquery(ur_exists)) or exists(subquery(rc_exists)),
          order_by: [asc: r.inserted_at, asc: r.id],
          limit: ^(limit + 1)

      q =
        case cursor do
          %{"inserted_at" => iat, "id" => id} ->
            {:ok, dt, _} = DateTime.from_iso8601(iat)

            from r in base,
              where: r.inserted_at > ^dt or (r.inserted_at == ^dt and r.id > ^id)

          _ ->
            base
        end

      entries = Repo.all(q)

      return_page(entries, limit)
    end
  end

  @doc """
  Returns paginated list of repositories.
  """
  def list_repositories_paginated(opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))
    base = from(r in Repository, order_by: [asc: r.inserted_at, asc: r.id], limit: ^(limit + 1))

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from r in base, where: r.inserted_at > ^dt or (r.inserted_at == ^dt and r.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)

    {page, next_cursor} =
      case length(entries) > limit do
        true ->
          trimmed = Enum.take(entries, limit)
          last = List.last(trimmed)

          {trimmed,
           Jutsu.Pagination.encode_cursor(%{
             "inserted_at" => DateTime.to_iso8601(last.inserted_at),
             "id" => last.id
           })}

        false ->
          {entries, nil}
      end

    %{entries: page, next_cursor: next_cursor}
  end

  @doc """
  Gets a single repository.

  Raises `Ecto.NoResultsError` if the Repository does not exist.
  """
  def get_repository!(id), do: Repo.get!(Repository, id)

  @doc """
  Gets a repository by URL.
  """
  def get_repository_by_url!(url), do: Repo.get_by!(Repository, url: url)

  @doc """
  Gets a repository by URL, returns nil if not found.
  """
  def get_repository_by_url(url), do: Repo.get_by(Repository, url: url)

  @doc """
  Gets a public repository by URL, returns nil if not found or if private.
  """
  def get_public_repository_by_url(url) do
    Repo.one(from r in Repository, where: r.url == ^url and r.visibility == ^:public)
  end

  @doc """
  Gets a public repository by ID, returns nil if not found or private.
  """
  def get_public_repository_by_id(id) do
    Repo.one(from r in Repository, where: r.id == ^id and r.visibility == ^:public)
  end

  @doc """
  Lists public repositories owned by a user (by username prefix in URL).
  """
  def list_public_repositories_by_owner(owner_username) do
    prefix = "#{owner_username}/"

    Repo.all(
      from r in Repository,
        where: r.visibility == ^:public and like(r.url, ^"#{prefix}%"),
        order_by: [desc: r.inserted_at]
    )
  end

  @doc """
  Creates a repository.

  Initializes a bare Git repository on the filesystem and grants
  the owner maintainer role.
  """
  def create_repository(attrs \\ %{}) do
    alias Ecto.Multi
    alias Jutsu.Git.Storage
    alias Jutsu.RBAC.{Role, UserRole}

    Multi.new()
    |> Multi.insert(:repo, Repository.changeset(%Repository{}, attrs))
    |> Multi.run(:jj_init, fn _repo, %{repo: repo} ->
      case Storage.init_bare(repo.url) do
        :ok -> {:ok, :initialized}
        {:error, reason} -> {:error, reason}
      end
    end)
    |> Multi.run(:grant_owner_role, fn _repo, %{repo: repo} ->
      # Grant owner role to the repository owner
      if repo.owner_user_id do
        case Repo.get_by(Role, name: "owner") do
          %Role{} = owner_role ->
            %UserRole{
              user_id: repo.owner_user_id,
              role_id: owner_role.id,
              scope_type: "repo",
              scope_id: repo.id,
              granted_at: DateTime.utc_now(),
              granted_by: repo.owner_user_id
            }
            |> UserRole.changeset(%{})
            |> Repo.insert()

          nil ->
            {:error, :owner_role_not_found}
        end
      else
        {:ok, :no_user_owner}
      end
    end)
    |> Repo.transaction()
    |> case do
      {:ok, %{repo: repo}} -> {:ok, repo}
      {:error, _step, reason, _changes} -> {:error, reason}
    end
  end

  @doc """
  Updates a repository.
  """
  def update_repository(%Repository{} = repository, attrs) do
    repository
    |> Repository.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a repository.
  """
  def delete_repository(%Repository{} = repository) do
    Repo.delete(repository)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking repository changes.
  """
  def change_repository(%Repository{} = repository, attrs \\ %{}) do
    Repository.changeset(repository, attrs)
  end

  # Repository Collaborators

  @doc """
  Returns paginated list of collaborators for a repository.
  """
  def list_repository_collaborators_by_repository_paginated(repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from rc in RepositoryCollaborator,
        where: rc.repository_id == ^repository_id,
        order_by: [asc: rc.inserted_at, asc: rc.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from rc in base, where: rc.inserted_at > ^dt or (rc.inserted_at == ^dt and rc.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)

    return_page(entries, limit)
  end

  @doc """
  Returns collaborators visible to a user for a repository.
  """
  def list_repository_collaborators_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
        from rc in RepositoryCollaborator,
          where: rc.repository_id == ^repository_id,
          order_by: [asc: rc.inserted_at, asc: rc.id],
          limit: ^(limit + 1)
      else
        from rc in RepositoryCollaborator,
          where:
            rc.repository_id == ^repository_id and
              exists(subquery(repo_accessible_query(user, repository_id))),
          order_by: [asc: rc.inserted_at, asc: rc.id],
          limit: ^(limit + 1)
      end

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from rc in base, where: rc.inserted_at > ^dt or (rc.inserted_at == ^dt and rc.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
  end

  @doc """
  Gets a single repository_collaborator.

  Raises `Ecto.NoResultsError` if the Repository collaborator does not exist.
  """
  def get_repository_collaborator!(id), do: Repo.get!(RepositoryCollaborator, id)

  @doc """
  Creates a repository_collaborator.
  """
  def create_repository_collaborator(attrs \\ %{}) do
    %RepositoryCollaborator{}
    |> RepositoryCollaborator.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a repository_collaborator.
  """
  def update_repository_collaborator(%RepositoryCollaborator{} = repository_collaborator, attrs) do
    repository_collaborator
    |> RepositoryCollaborator.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a repository_collaborator.
  """
  def delete_repository_collaborator(%RepositoryCollaborator{} = repository_collaborator) do
    Repo.delete(repository_collaborator)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking repository_collaborator changes.
  """
  def change_repository_collaborator(
        %RepositoryCollaborator{} = repository_collaborator,
        attrs \\ %{}
      ) do
    RepositoryCollaborator.changeset(repository_collaborator, attrs)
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
      from rc in RepositoryCollaborator,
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
