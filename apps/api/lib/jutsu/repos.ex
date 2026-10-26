defmodule Jutsu.Repos do
  @moduledoc """
  The Repos context for repository and collaborator operations.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{Repository, RepositoryCollaborator, RepositoryStar}

  # Bookmark delegates
  defdelegate list_bookmarks(), to: Jutsu.Repos.Bookmarks, as: :list

  # Simple list-all delegates for context tests
  def list_repository_collaborators, do: Repo.all(RepositoryCollaborator)
  def list_files, do: Repo.all(Jutsu.Repos.File)
  def list_commits, do: Repo.all(Jutsu.Repos.Commit)
  def list_issues, do: Repo.all(Jutsu.Repos.Issue)
  def list_pull_requests, do: Repo.all(Jutsu.Repos.PullRequest)

  # Repository operations

  @doc """
  Returns the list of repositories.
  """
  def list_repositories do
    Repo.all(from r in Repository, where: is_nil(r.deletion_status))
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
          where: is_nil(r.deletion_status),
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
            is_nil(r.deletion_status) and
              (r.visibility == ^:public or r.owner_user_id == ^user.id or
                 exists(subquery(ur_exists)) or exists(subquery(rc_exists))),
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
  Returns paginated list of public repositories.
  """
  def list_public_repositories_paginated(opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from r in Repository,
        where: r.visibility == ^:public and is_nil(r.deletion_status),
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
  end

  @doc """
  Returns paginated list of repositories.
  """
  def list_repositories_paginated(opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from(r in Repository,
        where: is_nil(r.deletion_status),
        order_by: [asc: r.inserted_at, asc: r.id],
        limit: ^(limit + 1)
      )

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
    Repo.one(
      from r in Repository,
        where: r.url == ^url and r.visibility == ^:public and is_nil(r.deletion_status)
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
    alias Ecto.Multi
    alias Jutsu.Git.Storage
    import Ecto.Changeset

    # If only the name changed (and not url), derive new url as "<owner>/<new_name>"
    # so filesystem move happens even when the client doesn't explicitly send url.
    changeset0 = Repository.changeset(repository, attrs)

    changeset =
      case {get_change(changeset0, :url), get_change(changeset0, :name)} do
        {nil, new_name} when is_binary(new_name) and new_name != "" ->
          owner =
            case String.split(repository.url || "", "/", parts: 2) do
              [own, _] -> own
              _ -> nil
            end

          if owner do
            put_change(changeset0, :url, owner <> "/" <> new_name)
          else
            changeset0
          end

        _ ->
          changeset0
      end

    if changeset.valid? do
      move_repo_if_url_changed(repository, changeset)
    else
      {:error, changeset}
    end
  end

  defp move_repo_if_url_changed(repository, changeset) do
    alias Ecto.Multi
    alias Jutsu.Git.Storage
    import Ecto.Changeset

    case get_change(changeset, :url) do
      nil ->
        Repo.update(changeset)

      new_url when is_binary(new_url) ->
        old_url = repository.url

        with {:ok, old_path} <- Storage.safe_repo_path(old_url),
             {:ok, new_path} <- Storage.safe_repo_path(new_url) do
          if new_url == old_url do
            Repo.update(changeset)
          else
            Multi.new()
            |> Multi.run(:ensure_owner_dir, fn _repo, _changes ->
              case Storage.ensure_owner_dir(new_url) do
                :ok -> {:ok, :dir_ensured}
                {:error, reason} -> {:error, reason}
              end
            end)
            |> Multi.run(:rename_fs, fn _repo, _changes ->
              cond do
                old_path == new_path ->
                  {:ok, :noop}

                not File.dir?(old_path) ->
                  {:error, {:old_repo_missing, old_path}}

                File.dir?(new_path) ->
                  {:error, {:destination_exists, new_path}}

                true ->
                  case File.rename(old_path, new_path) do
                    :ok -> {:ok, :renamed}
                    {:error, reason} -> {:error, {:rename_failed, reason}}
                  end
              end
            end)
            |> Multi.run(:repo_update, fn _repo, _changes ->
              case Repo.update(changeset) do
                {:ok, repo} ->
                  {:ok, repo}

                {:error, changeset} ->
                  _ =
                    if File.dir?(new_path) and not File.dir?(old_path) do
                      File.rename(new_path, old_path)
                    else
                      :ok
                    end

                  {:error, changeset}
              end
            end)
            |> Repo.transaction()
            |> case do
              {:ok, %{repo_update: repo}} -> {:ok, repo}
              {:error, _step, reason, _changes} -> {:error, reason}
            end
          end
        end
    end
  end

  @doc """
  Soft-deletes a repository by setting deletion_status to "pending"
  and enqueuing a background job to perform the actual deletion.
  """
  def delete_repository(%Repository{} = repository) do
    changeset = Repository.changeset(repository, %{deletion_status: "pending"})

    case Repo.update(changeset) do
      {:ok, updated} ->
        # Cancel any running or pending sync jobs for this repo
        Jutsu.Git.RepoSyncWorker.cancel_for_repository(updated.id)

        %{repository_id: updated.id, repository_url: updated.url}
        |> Jutsu.Git.RepoDeletionWorker.new()
        |> Oban.insert()

        {:ok, updated}

      {:error, changeset} ->
        {:error, changeset}
    end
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
    |> RepositoryCollaborator.update_changeset(attrs)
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

  # Repository Stars

  @doc """
  Returns paginated list of stars for a repository.
  """
  def list_repository_stars_by_repository_paginated(repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from rs in RepositoryStar,
        where: rs.repository_id == ^repository_id,
        order_by: [asc: rs.inserted_at, asc: rs.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from rs in base, where: rs.inserted_at > ^dt or (rs.inserted_at == ^dt and rs.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
  end

  @doc """
  Returns paginated list of repositories starred by a user.
  """
  def list_starred_repositories_by_user_paginated(user_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from rs in RepositoryStar,
        where: rs.user_id == ^user_id,
        order_by: [asc: rs.inserted_at, asc: rs.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from rs in base, where: rs.inserted_at > ^dt or (rs.inserted_at == ^dt and rs.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
  end

  @doc """
  Gets a single repository_star.

  Raises `Ecto.NoResultsError` if the RepositoryStar does not exist.
  """
  def get_repository_star!(id), do: Repo.get!(RepositoryStar, id)

  @doc """
  Gets a repository star by user and repository.

  Returns nil if the star does not exist.
  """
  def get_repository_star_by_user_and_repo(user_id, repository_id) do
    Repo.get_by(RepositoryStar, user_id: user_id, repository_id: repository_id)
  end

  @doc """
  Checks if a user has starred a repository.
  """
  def user_starred_repository?(user_id, repository_id) do
    Repo.exists?(
      from rs in RepositoryStar,
        where: rs.user_id == ^user_id and rs.repository_id == ^repository_id
    )
  end

  @doc """
  Stars a repository for a user.

  Increments the repository's stars_count in a transaction.
  """
  def create_repository_star(attrs \\ %{}) do
    alias Ecto.Multi

    changeset = RepositoryStar.changeset(%RepositoryStar{}, attrs)

    Multi.new()
    |> Multi.insert(:star, changeset)
    |> Multi.update_all(
      :increment_count,
      fn %{star: star} ->
        from r in Repository, where: r.id == ^star.repository_id
      end,
      inc: [stars_count: 1]
    )
    |> Repo.transaction()
    |> case do
      {:ok, %{star: star}} -> {:ok, star}
      {:error, :star, changeset, _changes} -> {:error, changeset}
      {:error, _step, reason, _changes} -> {:error, reason}
    end
  end

  @doc """
  Unstars a repository for a user.

  Decrements the repository's stars_count in a transaction.
  """
  def delete_repository_star(%RepositoryStar{} = repository_star) do
    alias Ecto.Multi

    Multi.new()
    |> Multi.delete(:star, repository_star)
    |> Multi.update_all(
      :decrement_count,
      from(r in Repository,
        where: r.id == ^repository_star.repository_id and r.stars_count > 0
      ),
      inc: [stars_count: -1]
    )
    |> Repo.transaction()
    |> case do
      {:ok, %{star: star}} -> {:ok, star}
      {:error, _step, reason, _changes} -> {:error, reason}
    end
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking repository_star changes.
  """
  def change_repository_star(%RepositoryStar{} = repository_star, attrs \\ %{}) do
    RepositoryStar.changeset(repository_star, attrs)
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
          (r.visibility == ^:public or r.owner_user_id == ^user.id or
             exists(subquery(ur_exists)) or exists(subquery(rc_exists))),
      select: 1
  end

  alias Jutsu.Repos.Commit

  def get_user_contributions(user_id, opts \\ %{}) do
    include_private = Map.get(opts, :include_private, false)
    days = Map.get(opts, :days, 365)
    start_date = DateTime.utc_now() |> DateTime.add(-days, :day) |> DateTime.truncate(:second)

    base =
      from c in Commit,
        join: r in Repository,
        on: c.repository_id == r.id,
        where: c.author_id == ^user_id and c.committed_at >= ^start_date

    q =
      if include_private do
        base
      else
        from [c, r] in base, where: r.visibility == ^:public
      end

    contributions =
      from [c, r] in q,
        group_by: fragment("DATE(?)", c.committed_at),
        select: {fragment("DATE(?)", c.committed_at), count(c.id)},
        order_by: fragment("DATE(?)", c.committed_at)

    results = Repo.all(contributions)

    contribution_list =
      Enum.map(results, fn {date, count} ->
        %{date: Date.to_iso8601(date), count: count}
      end)

    total = results |> Enum.map(&elem(&1, 1)) |> Enum.sum()

    %{
      contributions: contribution_list,
      total: total,
      start_date: DateTime.to_date(start_date) |> Date.to_iso8601(),
      end_date: Date.utc_today() |> Date.to_iso8601()
    }
  end
end
