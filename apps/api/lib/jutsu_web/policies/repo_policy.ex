defmodule JutsuWeb.Policies.RepoPolicy do
  @behaviour Bodyguard.Policy

  defp is_admin?(actor_id) do
    Jutsu.RBAC.user_has_role?(actor_id, "admin", "system", nil)
  end

  def authorize(:read_repository, nil, %{visibility: :public}), do: :ok
  def authorize(:read_repository, nil, _repo), do: {:error, :unauthorized}

  def authorize(:read_repository, %{id: actor_id}, %{
        id: repo_id,
        visibility: visibility,
        owner_user_id: owner_user_id
      }) do
    cond do
      is_admin?(actor_id) -> :ok
      visibility == :public -> :ok
      actor_id == owner_user_id -> :ok
      Jutsu.RBAC.user_is_repo_collaborator?(actor_id, repo_id) -> :ok
      Jutsu.RBAC.user_has_any_repo_role?(actor_id, repo_id) -> :ok
      true -> {:error, :unauthorized}
    end
  end

  def authorize(:delete_repository, %{id: actor_id}, %{id: repo_id}) do
    cond do
      is_admin?(actor_id) -> :ok
      Jutsu.RBAC.user_has_permission?(actor_id, "repo:delete", "repo", repo_id) -> :ok
      true -> {:error, :unauthorized}
    end
  end

  def authorize(:admin_repository, %{id: actor_id}, %{id: repo_id, owner_user_id: owner_user_id}) do
    cond do
      is_admin?(actor_id) -> :ok
      actor_id == owner_user_id -> :ok
      Jutsu.RBAC.user_has_permission?(actor_id, "repo:admin", "repo", repo_id) -> :ok
      true -> {:error, :unauthorized}
    end
  end

  def authorize(:update_repository, %{id: actor_id}, %{id: repo_id}) do
    cond do
      is_admin?(actor_id) -> :ok
      Jutsu.RBAC.user_has_permission?(actor_id, "repo:admin", "repo", repo_id) -> :ok
      Jutsu.RBAC.user_has_permission?(actor_id, "repo:maintain", "repo", repo_id) -> :ok
      true -> {:error, :unauthorized}
    end
  end

  def authorize(action, %{id: actor_id}, %{id: repo_id, owner_user_id: owner_user_id})
      when action in [:create_bookmark, :write_repository] do
    cond do
      is_admin?(actor_id) -> :ok
      actor_id == owner_user_id -> :ok
      Jutsu.RBAC.user_can_write_repo?(actor_id, repo_id) -> :ok
      true -> {:error, :unauthorized}
    end
  end

  def authorize(:merge_pull_request, %{id: actor_id}, %{id: repo_id, owner_user_id: owner_user_id}) do
    cond do
      is_admin?(actor_id) -> :ok
      actor_id == owner_user_id -> :ok
      Jutsu.RBAC.user_has_permission?(actor_id, "repo:maintain", "repo", repo_id) -> :ok
      true -> {:error, :unauthorized}
    end
  end

  def authorize(:create_repository, _actor, _params), do: :ok

  def authorize(_action, %{id: actor_id}, _target) do
    if is_admin?(actor_id), do: :ok, else: {:error, :unauthorized}
  end
end
