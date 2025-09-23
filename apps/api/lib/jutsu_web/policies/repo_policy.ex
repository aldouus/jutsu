defmodule JutsuWeb.Policies.RepoPolicy do
  @behaviour Bodyguard.Policy

  def authorize(_action, %{id: actor_id}, _target) do
    if Jutsu.RBAC.user_has_role?(actor_id, "admin", "system", nil), do: :ok, else: {:next, nil}
  end

  # Read repository: public, collaborator, or repo-scoped role
  def authorize(:read_repository, %{id: actor_id}, %{id: repo_id, visibility: visibility}) do
    cond do
      visibility == :public -> :ok
      Jutsu.RBAC.user_is_repo_collaborator?(actor_id, repo_id) -> :ok
      Jutsu.RBAC.user_has_any_repo_role?(actor_id, repo_id) -> :ok
      true -> {:error, :unauthorized}
    end
  end

  # Write operations: collaborator or repo-scoped role
  def authorize(action, %{id: actor_id}, %{id: repo_id})
      when action in [:update_repository, :delete_repository, :create_branch, :write_repository] do
    if Jutsu.RBAC.user_is_repo_collaborator?(actor_id, repo_id) or
         Jutsu.RBAC.user_has_any_repo_role?(actor_id, repo_id),
       do: :ok,
       else: {:error, :unauthorized}
  end

  # Creating repository: allowed to any authenticated user
  def authorize(:create_repository, _actor, _params), do: :ok

  # Fallback
  def authorize(_action, _actor, _target), do: {:error, :unauthorized}
end
