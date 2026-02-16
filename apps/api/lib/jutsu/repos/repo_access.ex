defmodule Jutsu.Repos.RepoAccess do
  @moduledoc """
  Shared query helpers for repository access control.
  """

  import Ecto.Query

  alias Jutsu.Repos.Repository

  @doc """
  Returns a query that checks if the given user can access the repository.
  For unauthenticated users (nil), only public repos are accessible.
  For authenticated users, checks visibility, roles, and collaborator status.
  """
  def accessible_query(nil, repository_id) do
    from r in Repository,
      where: r.id == ^repository_id and r.visibility == ^:public,
      select: 1
  end

  def accessible_query(user, repository_id) do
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
          (r.visibility == ^:public or r.owner_user_id == ^user.id or
             exists(subquery(ur_exists)) or exists(subquery(rc_exists))),
      select: 1
  end

  @doc """
  Checks if the user is a system admin.
  Returns false for nil users.
  """
  def is_admin?(nil), do: false
  def is_admin?(%{id: user_id}), do: Jutsu.RBAC.user_has_role?(user_id, "admin", "system", nil)
end
