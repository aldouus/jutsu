defmodule Jutsu.Repos do
  @moduledoc """
  The Repos context.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.Repository

  @doc """
  Returns the list of repositories.

  ## Examples

      iex> list_repositories()
      [%Repository{}, ...]

  """
  def list_repositories do
    Repo.all(Repository)
  end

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
        from rc in Jutsu.Repos.RepositoryCollaborator,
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

  ## Examples

      iex> get_repository!(123)
      %Repository{}

      iex> get_repository!(456)
      ** (Ecto.NoResultsError)

  """
  def get_repository!(id), do: Repo.get!(Repository, id)

  @doc """
  Creates a repository.

  ## Examples

      iex> create_repository(%{field: value})
      {:ok, %Repository{}}

      iex> create_repository(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_repository(attrs \\ %{}) do
    %Repository{}
    |> Repository.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a repository.

  ## Examples

      iex> update_repository(repository, %{field: new_value})
      {:ok, %Repository{}}

      iex> update_repository(repository, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_repository(%Repository{} = repository, attrs) do
    repository
    |> Repository.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a repository.

  ## Examples

      iex> delete_repository(repository)
      {:ok, %Repository{}}

      iex> delete_repository(repository)
      {:error, %Ecto.Changeset{}}

  """
  def delete_repository(%Repository{} = repository) do
    Repo.delete(repository)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking repository changes.

  ## Examples

      iex> change_repository(repository)
      %Ecto.Changeset{data: %Repository{}}

  """
  def change_repository(%Repository{} = repository, attrs \\ %{}) do
    Repository.changeset(repository, attrs)
  end

  alias Jutsu.Repos.RepositoryCollaborator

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
  Gets a single repository_collaborator.

  Raises `Ecto.NoResultsError` if the Repository collaborator does not exist.

  ## Examples

      iex> get_repository_collaborator!(123)
      %RepositoryCollaborator{}

      iex> get_repository_collaborator!(456)
      ** (Ecto.NoResultsError)

  """
  def get_repository_collaborator!(id), do: Repo.get!(RepositoryCollaborator, id)

  @doc """
  Creates a repository_collaborator.

  ## Examples

      iex> create_repository_collaborator(%{field: value})
      {:ok, %RepositoryCollaborator{}}

      iex> create_repository_collaborator(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_repository_collaborator(attrs \\ %{}) do
    %RepositoryCollaborator{}
    |> RepositoryCollaborator.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a repository_collaborator.

  ## Examples

      iex> update_repository_collaborator(repository_collaborator, %{field: new_value})
      {:ok, %RepositoryCollaborator{}}

      iex> update_repository_collaborator(repository_collaborator, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_repository_collaborator(%RepositoryCollaborator{} = repository_collaborator, attrs) do
    repository_collaborator
    |> RepositoryCollaborator.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a repository_collaborator.

  ## Examples

      iex> delete_repository_collaborator(repository_collaborator)
      {:ok, %RepositoryCollaborator{}}

      iex> delete_repository_collaborator(repository_collaborator)
      {:error, %Ecto.Changeset{}}

  """
  def delete_repository_collaborator(%RepositoryCollaborator{} = repository_collaborator) do
    Repo.delete(repository_collaborator)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking repository_collaborator changes.

  ## Examples

      iex> change_repository_collaborator(repository_collaborator)
      %Ecto.Changeset{data: %RepositoryCollaborator{}}

  """
  def change_repository_collaborator(
        %RepositoryCollaborator{} = repository_collaborator,
        attrs \\ %{}
      ) do
    RepositoryCollaborator.changeset(repository_collaborator, attrs)
  end

  alias Jutsu.Repos.Branch

  def list_branches_by_repository_paginated(repository_id, opts \\ %{}) do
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

  def list_branches_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    repo_scope_q = repo_accessible_query(user, repository_id)

    base =
      if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
        from b in Jutsu.Repos.Branch,
          where: b.repository_id == ^repository_id,
          order_by: [asc: b.inserted_at, asc: b.id],
          limit: ^(limit + 1)
      else
        from b in Jutsu.Repos.Branch,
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

  ## Examples

      iex> get_branch!(123)
      %Branch{}

      iex> get_branch!(456)
      ** (Ecto.NoResultsError)

  """
  def get_branch!(id), do: Repo.get!(Branch, id)

  @doc """
  Creates a branch.

  ## Examples

      iex> create_branch(%{field: value})
      {:ok, %Branch{}}

      iex> create_branch(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_branch(attrs \\ %{}) do
    %Branch{}
    |> Branch.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a branch.

  ## Examples

      iex> update_branch(branch, %{field: new_value})
      {:ok, %Branch{}}

      iex> update_branch(branch, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_branch(%Branch{} = branch, attrs) do
    branch
    |> Branch.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a branch.

  ## Examples

      iex> delete_branch(branch)
      {:ok, %Branch{}}

      iex> delete_branch(branch)
      {:error, %Ecto.Changeset{}}

  """
  def delete_branch(%Branch{} = branch) do
    Repo.delete(branch)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking branch changes.

  ## Examples

      iex> change_branch(branch)
      %Ecto.Changeset{data: %Branch{}}

  """
  def change_branch(%Branch{} = branch, attrs \\ %{}) do
    Branch.changeset(branch, attrs)
  end

  alias Jutsu.Repos.File

  def list_files_by_repository_paginated(repository_id, opts \\ %{}) do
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

  def list_files_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    repo_scope_q = repo_accessible_query(user, repository_id)

    base =
      if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
        from f in Jutsu.Repos.File,
          where: f.repository_id == ^repository_id,
          order_by: [asc: f.inserted_at, asc: f.id],
          limit: ^(limit + 1)
      else
        from f in Jutsu.Repos.File,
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

  ## Examples

      iex> get_file!(123)
      %File{}

      iex> get_file!(456)
      ** (Ecto.NoResultsError)

  """
  def get_file!(id), do: Repo.get!(File, id)

  @doc """
  Creates a file.

  ## Examples

      iex> create_file(%{field: value})
      {:ok, %File{}}

      iex> create_file(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_file(attrs \\ %{}) do
    %File{}
    |> File.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a file.

  ## Examples

      iex> update_file(file, %{field: new_value})
      {:ok, %File{}}

      iex> update_file(file, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_file(%File{} = file, attrs) do
    file
    |> File.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a file.

  ## Examples

      iex> delete_file(file)
      {:ok, %File{}}

      iex> delete_file(file)
      {:error, %Ecto.Changeset{}}

  """
  def delete_file(%File{} = file) do
    Repo.delete(file)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking file changes.

  ## Examples

      iex> change_file(file)
      %Ecto.Changeset{data: %File{}}

  """
  def change_file(%File{} = file, attrs \\ %{}) do
    File.changeset(file, attrs)
  end

  alias Jutsu.Repos.Blob

  @doc """
  Returns the list of blobs.

  ## Examples

      iex> list_blobs()
      [%Blob{}, ...]

  """
  def list_blobs do
    Repo.all(Blob)
  end

  @doc """
  Gets a single blob.

  Raises `Ecto.NoResultsError` if the Blob does not exist.

  ## Examples

      iex> get_blob!(123)
      %Blob{}

      iex> get_blob!(456)
      ** (Ecto.NoResultsError)

  """
  def get_blob!(id), do: Repo.get!(Blob, id)

  @doc """
  Creates a blob.

  ## Examples

      iex> create_blob(%{field: value})
      {:ok, %Blob{}}

      iex> create_blob(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_blob(attrs \\ %{}) do
    %Blob{}
    |> Blob.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a blob.

  ## Examples

      iex> update_blob(blob, %{field: new_value})
      {:ok, %Blob{}}

      iex> update_blob(blob, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_blob(%Blob{} = blob, attrs) do
    blob
    |> Blob.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a blob.

  ## Examples

      iex> delete_blob(blob)
      {:ok, %Blob{}}

      iex> delete_blob(blob)
      {:error, %Ecto.Changeset{}}

  """
  def delete_blob(%Blob{} = blob) do
    Repo.delete(blob)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking blob changes.

  ## Examples

      iex> change_blob(blob)
      %Ecto.Changeset{data: %Blob{}}

  """
  def change_blob(%Blob{} = blob, attrs \\ %{}) do
    Blob.changeset(blob, attrs)
  end

  alias Jutsu.Repos.Commit

  def list_commits_by_repository_paginated(repository_id, opts \\ %{}) do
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

  def list_commits_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    repo_scope_q = repo_accessible_query(user, repository_id)

    base =
      if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
        from c in Jutsu.Repos.Commit,
          where: c.repository_id == ^repository_id,
          order_by: [asc: c.inserted_at, asc: c.id],
          limit: ^(limit + 1)
      else
        from c in Jutsu.Repos.Commit,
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

  ## Examples

      iex> get_commit!(123)
      %Commit{}

      iex> get_commit!(456)
      ** (Ecto.NoResultsError)

  """
  def get_commit!(id), do: Repo.get!(Commit, id)

  @doc """
  Creates a commit.

  ## Examples

      iex> create_commit(%{field: value})
      {:ok, %Commit{}}

      iex> create_commit(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_commit(attrs \\ %{}) do
    %Commit{}
    |> Commit.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a commit.

  ## Examples

      iex> update_commit(commit, %{field: new_value})
      {:ok, %Commit{}}

      iex> update_commit(commit, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_commit(%Commit{} = commit, attrs) do
    commit
    |> Commit.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a commit.

  ## Examples

      iex> delete_commit(commit)
      {:ok, %Commit{}}

      iex> delete_commit(commit)
      {:error, %Ecto.Changeset{}}

  """
  def delete_commit(%Commit{} = commit) do
    Repo.delete(commit)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking commit changes.

  ## Examples

      iex> change_commit(commit)
      %Ecto.Changeset{data: %Commit{}}

  """
  def change_commit(%Commit{} = commit, attrs \\ %{}) do
    Commit.changeset(commit, attrs)
  end

  alias Jutsu.Repos.CommitParent

  @doc """
  Returns the list of commit_parents.

  ## Examples

      iex> list_commit_parents()
      [%CommitParent{}, ...]

  """
  def list_commit_parents do
    Repo.all(CommitParent)
  end

  @doc """
  Gets a single commit_parent.

  Raises `Ecto.NoResultsError` if the Commit parent does not exist.

  ## Examples

      iex> get_commit_parent!(123)
      %CommitParent{}

      iex> get_commit_parent!(456)
      ** (Ecto.NoResultsError)

  """
  def get_commit_parent!(id), do: Repo.get!(CommitParent, id)

  @doc """
  Creates a commit_parent.

  ## Examples

      iex> create_commit_parent(%{field: value})
      {:ok, %CommitParent{}}

      iex> create_commit_parent(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_commit_parent(attrs \\ %{}) do
    %CommitParent{}
    |> CommitParent.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a commit_parent.

  ## Examples

      iex> update_commit_parent(commit_parent, %{field: new_value})
      {:ok, %CommitParent{}}

      iex> update_commit_parent(commit_parent, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_commit_parent(%CommitParent{} = commit_parent, attrs) do
    commit_parent
    |> CommitParent.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a commit_parent.

  ## Examples

      iex> delete_commit_parent(commit_parent)
      {:ok, %CommitParent{}}

      iex> delete_commit_parent(commit_parent)
      {:error, %Ecto.Changeset{}}

  """
  def delete_commit_parent(%CommitParent{} = commit_parent) do
    Repo.delete(commit_parent)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking commit_parent changes.

  ## Examples

      iex> change_commit_parent(commit_parent)
      %Ecto.Changeset{data: %CommitParent{}}

  """
  def change_commit_parent(%CommitParent{} = commit_parent, attrs \\ %{}) do
    CommitParent.changeset(commit_parent, attrs)
  end

  alias Jutsu.Repos.CommitFile

  @doc """
  Returns the list of commit_files.

  ## Examples

      iex> list_commit_files()
      [%CommitFile{}, ...]

  """
  def list_commit_files do
    Repo.all(CommitFile)
  end

  @doc """
  Gets a single commit_file.

  Raises `Ecto.NoResultsError` if the Commit file does not exist.

  ## Examples

      iex> get_commit_file!(123)
      %CommitFile{}

      iex> get_commit_file!(456)
      ** (Ecto.NoResultsError)

  """
  def get_commit_file!(id), do: Repo.get!(CommitFile, id)

  @doc """
  Creates a commit_file.

  ## Examples

      iex> create_commit_file(%{field: value})
      {:ok, %CommitFile{}}

      iex> create_commit_file(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_commit_file(attrs \\ %{}) do
    %CommitFile{}
    |> CommitFile.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a commit_file.

  ## Examples

      iex> update_commit_file(commit_file, %{field: new_value})
      {:ok, %CommitFile{}}

      iex> update_commit_file(commit_file, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_commit_file(%CommitFile{} = commit_file, attrs) do
    commit_file
    |> CommitFile.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a commit_file.

  ## Examples

      iex> delete_commit_file(commit_file)
      {:ok, %CommitFile{}}

      iex> delete_commit_file(commit_file)
      {:error, %Ecto.Changeset{}}

  """
  def delete_commit_file(%CommitFile{} = commit_file) do
    Repo.delete(commit_file)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking commit_file changes.

  ## Examples

      iex> change_commit_file(commit_file)
      %Ecto.Changeset{data: %CommitFile{}}

  """
  def change_commit_file(%CommitFile{} = commit_file, attrs \\ %{}) do
    CommitFile.changeset(commit_file, attrs)
  end

  alias Jutsu.Repos.PullRequest

  def list_pull_requests_by_repository_paginated(repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from p in PullRequest,
        where: p.repository_id == ^repository_id,
        order_by: [asc: p.inserted_at, asc: p.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from p in base, where: p.inserted_at > ^dt or (p.inserted_at == ^dt and p.id > ^id)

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

  def list_pull_requests_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    repo_scope_q =
      from r in Repository,
        as: :repo,
        where:
          r.id == ^repository_id and
            (r.visibility == ^:public or
               exists(
                 subquery(
                   from ur in Jutsu.RBAC.UserRole,
                     where:
                       ur.user_id == ^user.id and ur.scope_type == "repo" and
                         ur.scope_id == ^repository_id,
                     select: 1
                 )
               ) or
               exists(
                 subquery(
                   from rc in Jutsu.Repos.RepositoryCollaborator,
                     where:
                       rc.subject_type == "user" and rc.subject_id == ^user.id and
                         rc.repository_id == ^repository_id,
                     select: 1
                 )
               ))

    base =
      if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
        from p in Jutsu.Repos.PullRequest,
          where: p.repository_id == ^repository_id,
          order_by: [asc: p.inserted_at, asc: p.id],
          limit: ^(limit + 1)
      else
        from p in Jutsu.Repos.PullRequest,
          where: p.repository_id == ^repository_id and exists(subquery(repo_scope_q)),
          order_by: [asc: p.inserted_at, asc: p.id],
          limit: ^(limit + 1)
      end

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from p in base, where: p.inserted_at > ^dt or (p.inserted_at == ^dt and p.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
  end

  @doc """
  Gets a single pull_request.

  Raises `Ecto.NoResultsError` if the Pull request does not exist.

  ## Examples

      iex> get_pull_request!(123)
      %PullRequest{}

      iex> get_pull_request!(456)
      ** (Ecto.NoResultsError)

  """
  def get_pull_request!(id), do: Repo.get!(PullRequest, id)

  @doc """
  Creates a pull_request.

  ## Examples

      iex> create_pull_request(%{field: value})
      {:ok, %PullRequest{}}

      iex> create_pull_request(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_pull_request(attrs \\ %{}) do
    %PullRequest{}
    |> PullRequest.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a pull_request.

  ## Examples

      iex> update_pull_request(pull_request, %{field: new_value})
      {:ok, %PullRequest{}}

      iex> update_pull_request(pull_request, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_pull_request(%PullRequest{} = pull_request, attrs) do
    pull_request
    |> PullRequest.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a pull_request.

  ## Examples

      iex> delete_pull_request(pull_request)
      {:ok, %PullRequest{}}

      iex> delete_pull_request(pull_request)
      {:error, %Ecto.Changeset{}}

  """
  def delete_pull_request(%PullRequest{} = pull_request) do
    Repo.delete(pull_request)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking pull_request changes.

  ## Examples

      iex> change_pull_request(pull_request)
      %Ecto.Changeset{data: %PullRequest{}}

  """
  def change_pull_request(%PullRequest{} = pull_request, attrs \\ %{}) do
    PullRequest.changeset(pull_request, attrs)
  end

  alias Jutsu.Repos.PullRequestAssignee

  @doc """
  Returns the list of pull_request_assignees.

  ## Examples

      iex> list_pull_request_assignees()
      [%PullRequestAssignee{}, ...]

  """
  def list_pull_request_assignees do
    Repo.all(PullRequestAssignee)
  end

  @doc """
  Gets a single pull_request_assignee.

  Raises `Ecto.NoResultsError` if the Pull request assignee does not exist.

  ## Examples

      iex> get_pull_request_assignee!(123)
      %PullRequestAssignee{}

      iex> get_pull_request_assignee!(456)
      ** (Ecto.NoResultsError)

  """
  def get_pull_request_assignee!(id), do: Repo.get!(PullRequestAssignee, id)

  @doc """
  Creates a pull_request_assignee.

  ## Examples

      iex> create_pull_request_assignee(%{field: value})
      {:ok, %PullRequestAssignee{}}

      iex> create_pull_request_assignee(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_pull_request_assignee(attrs \\ %{}) do
    %PullRequestAssignee{}
    |> PullRequestAssignee.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a pull_request_assignee.

  ## Examples

      iex> update_pull_request_assignee(pull_request_assignee, %{field: new_value})
      {:ok, %PullRequestAssignee{}}

      iex> update_pull_request_assignee(pull_request_assignee, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_pull_request_assignee(%PullRequestAssignee{} = pull_request_assignee, attrs) do
    pull_request_assignee
    |> PullRequestAssignee.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a pull_request_assignee.

  ## Examples

      iex> delete_pull_request_assignee(pull_request_assignee)
      {:ok, %PullRequestAssignee{}}

      iex> delete_pull_request_assignee(pull_request_assignee)
      {:error, %Ecto.Changeset{}}

  """
  def delete_pull_request_assignee(%PullRequestAssignee{} = pull_request_assignee) do
    Repo.delete(pull_request_assignee)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking pull_request_assignee changes.

  ## Examples

      iex> change_pull_request_assignee(pull_request_assignee)
      %Ecto.Changeset{data: %PullRequestAssignee{}}

  """
  def change_pull_request_assignee(%PullRequestAssignee{} = pull_request_assignee, attrs \\ %{}) do
    PullRequestAssignee.changeset(pull_request_assignee, attrs)
  end

  alias Jutsu.Repos.PullRequestReview

  @doc """
  Returns the list of pull_request_reviews.

  ## Examples

      iex> list_pull_request_reviews()
      [%PullRequestReview{}, ...]

  """
  def list_pull_request_reviews do
    Repo.all(PullRequestReview)
  end

  @doc """
  Gets a single pull_request_review.

  Raises `Ecto.NoResultsError` if the Pull request review does not exist.

  ## Examples

      iex> get_pull_request_review!(123)
      %PullRequestReview{}

      iex> get_pull_request_review!(456)
      ** (Ecto.NoResultsError)

  """
  def get_pull_request_review!(id), do: Repo.get!(PullRequestReview, id)

  @doc """
  Creates a pull_request_review.

  ## Examples

      iex> create_pull_request_review(%{field: value})
      {:ok, %PullRequestReview{}}

      iex> create_pull_request_review(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_pull_request_review(attrs \\ %{}) do
    %PullRequestReview{}
    |> PullRequestReview.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a pull_request_review.

  ## Examples

      iex> update_pull_request_review(pull_request_review, %{field: new_value})
      {:ok, %PullRequestReview{}}

      iex> update_pull_request_review(pull_request_review, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_pull_request_review(%PullRequestReview{} = pull_request_review, attrs) do
    pull_request_review
    |> PullRequestReview.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a pull_request_review.

  ## Examples

      iex> delete_pull_request_review(pull_request_review)
      {:ok, %PullRequestReview{}}

      iex> delete_pull_request_review(pull_request_review)
      {:error, %Ecto.Changeset{}}

  """
  def delete_pull_request_review(%PullRequestReview{} = pull_request_review) do
    Repo.delete(pull_request_review)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking pull_request_review changes.

  ## Examples

      iex> change_pull_request_review(pull_request_review)
      %Ecto.Changeset{data: %PullRequestReview{}}

  """
  def change_pull_request_review(%PullRequestReview{} = pull_request_review, attrs \\ %{}) do
    PullRequestReview.changeset(pull_request_review, attrs)
  end

  alias Jutsu.Repos.Issue

  def list_issues_by_repository_paginated(repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from i in Issue,
        where: i.repository_id == ^repository_id,
        order_by: [asc: i.inserted_at, asc: i.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from i in base, where: i.inserted_at > ^dt or (i.inserted_at == ^dt and i.id > ^id)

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

  def list_issues_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    repo_scope_q =
      from r in Repository,
        as: :repo,
        where:
          r.id == ^repository_id and
            (r.visibility == ^:public or
               exists(
                 subquery(
                   from ur in Jutsu.RBAC.UserRole,
                     where:
                       ur.user_id == ^user.id and ur.scope_type == "repo" and
                         ur.scope_id == ^repository_id,
                     select: 1
                 )
               ) or
               exists(
                 subquery(
                   from rc in Jutsu.Repos.RepositoryCollaborator,
                     where:
                       rc.subject_type == "user" and rc.subject_id == ^user.id and
                         rc.repository_id == ^repository_id,
                     select: 1
                 )
               ))

    base =
      if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
        from i in Jutsu.Repos.Issue,
          where: i.repository_id == ^repository_id,
          order_by: [asc: i.inserted_at, asc: i.id],
          limit: ^(limit + 1)
      else
        from i in Jutsu.Repos.Issue,
          where: i.repository_id == ^repository_id and exists(subquery(repo_scope_q)),
          order_by: [asc: i.inserted_at, asc: i.id],
          limit: ^(limit + 1)
      end

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from i in base, where: i.inserted_at > ^dt or (i.inserted_at == ^dt and i.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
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

  def list_repository_collaborators_visible_to_user(user, repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
        from rc in Jutsu.Repos.RepositoryCollaborator,
          where: rc.repository_id == ^repository_id,
          order_by: [asc: rc.inserted_at, asc: rc.id],
          limit: ^(limit + 1)
      else
        from rc in Jutsu.Repos.RepositoryCollaborator,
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
  Gets a single issue.

  Raises `Ecto.NoResultsError` if the Issue does not exist.

  ## Examples

      iex> get_issue!(123)
      %Issue{}

      iex> get_issue!(456)
      ** (Ecto.NoResultsError)

  """
  def get_issue!(id), do: Repo.get!(Issue, id)

  @doc """
  Creates a issue.

  ## Examples

      iex> create_issue(%{field: value})
      {:ok, %Issue{}}

      iex> create_issue(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_issue(attrs \\ %{}) do
    %Issue{}
    |> Issue.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a issue.

  ## Examples

      iex> update_issue(issue, %{field: new_value})
      {:ok, %Issue{}}

      iex> update_issue(issue, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_issue(%Issue{} = issue, attrs) do
    issue
    |> Issue.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a issue.

  ## Examples

      iex> delete_issue(issue)
      {:ok, %Issue{}}

      iex> delete_issue(issue)
      {:error, %Ecto.Changeset{}}

  """
  def delete_issue(%Issue{} = issue) do
    Repo.delete(issue)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking issue changes.

  ## Examples

      iex> change_issue(issue)
      %Ecto.Changeset{data: %Issue{}}

  """
  def change_issue(%Issue{} = issue, attrs \\ %{}) do
    Issue.changeset(issue, attrs)
  end

  alias Jutsu.Repos.IssueAssignee

  @doc """
  Returns the list of issue_assignees.

  ## Examples

      iex> list_issue_assignees()
      [%IssueAssignee{}, ...]

  """
  def list_issue_assignees do
    Repo.all(IssueAssignee)
  end

  @doc """
  Gets a single issue_assignee.

  Raises `Ecto.NoResultsError` if the Issue assignee does not exist.

  ## Examples

      iex> get_issue_assignee!(123)
      %IssueAssignee{}

      iex> get_issue_assignee!(456)
      ** (Ecto.NoResultsError)

  """
  def get_issue_assignee!(id), do: Repo.get!(IssueAssignee, id)

  @doc """
  Creates a issue_assignee.

  ## Examples

      iex> create_issue_assignee(%{field: value})
      {:ok, %IssueAssignee{}}

      iex> create_issue_assignee(%{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def create_issue_assignee(attrs \\ %{}) do
    %IssueAssignee{}
    |> IssueAssignee.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a issue_assignee.

  ## Examples

      iex> update_issue_assignee(issue_assignee, %{field: new_value})
      {:ok, %IssueAssignee{}}

      iex> update_issue_assignee(issue_assignee, %{field: bad_value})
      {:error, %Ecto.Changeset{}}

  """
  def update_issue_assignee(%IssueAssignee{} = issue_assignee, attrs) do
    issue_assignee
    |> IssueAssignee.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a issue_assignee.

  ## Examples

      iex> delete_issue_assignee(issue_assignee)
      {:ok, %IssueAssignee{}}

      iex> delete_issue_assignee(issue_assignee)
      {:error, %Ecto.Changeset{}}

  """
  def delete_issue_assignee(%IssueAssignee{} = issue_assignee) do
    Repo.delete(issue_assignee)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking issue_assignee changes.

  ## Examples

      iex> change_issue_assignee(issue_assignee)
      %Ecto.Changeset{data: %IssueAssignee{}}

  """
  def change_issue_assignee(%IssueAssignee{} = issue_assignee, attrs \\ %{}) do
    IssueAssignee.changeset(issue_assignee, attrs)
  end
end
