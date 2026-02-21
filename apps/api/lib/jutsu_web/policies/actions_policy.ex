defmodule JutsuWeb.Policies.ActionsPolicy do
  @behaviour Bodyguard.Policy

  defp is_admin?(actor_id) do
    Jutsu.RBAC.user_has_role?(actor_id, "admin", "system", nil)
  end

  # Read actions: public repos anyone, private repos collaborators+
  def authorize(:actions_read, nil, %{visibility: :public}), do: :ok
  def authorize(:actions_read, nil, _repo), do: {:error, :unauthorized}

  def authorize(:actions_read, %{id: actor_id}, %{id: repo_id, visibility: visibility}) do
    cond do
      is_admin?(actor_id) -> :ok
      visibility == :public -> :ok
      Jutsu.RBAC.user_has_permission?(actor_id, "actions:read", "repo", repo_id) -> :ok
      Jutsu.RBAC.user_has_any_repo_role?(actor_id, repo_id) -> :ok
      true -> {:error, :unauthorized}
    end
  end

  # Write actions: trigger re-runs, cancel
  def authorize(:actions_write, nil, _repo), do: {:error, :unauthorized}

  def authorize(:actions_write, %{id: actor_id}, %{id: repo_id}) do
    cond do
      is_admin?(actor_id) -> :ok
      Jutsu.RBAC.user_has_permission?(actor_id, "actions:write", "repo", repo_id) -> :ok
      true -> {:error, :unauthorized}
    end
  end

  # Admin actions: manage runners, secrets, variables
  def authorize(:actions_admin, nil, _repo), do: {:error, :unauthorized}

  def authorize(:actions_admin, %{id: actor_id}, %{id: repo_id}) do
    cond do
      is_admin?(actor_id) -> :ok
      Jutsu.RBAC.user_has_permission?(actor_id, "actions:admin", "repo", repo_id) -> :ok
      true -> {:error, :unauthorized}
    end
  end
end
