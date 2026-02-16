defmodule JutsuWeb.Policies.UserPolicy do
  @behaviour Bodyguard.Policy

  def authorize(:admin_only, %{id: actor_id} = _actor, _target) do
    case Jutsu.RBAC.user_has_role?(actor_id, "admin", "system", nil) do
      true -> :ok
      _ -> {:error, :unauthorized}
    end
  end

  # Read user: self or admin
  def authorize(:read_user, %{id: actor_id}, target_user_id) when is_binary(target_user_id) do
    cond do
      actor_id == target_user_id -> :ok
      Jutsu.RBAC.user_has_role?(actor_id, "admin", "system", nil) -> :ok
      true -> {:error, :unauthorized}
    end
  end

  # Update/Delete user: self or admin
  def authorize(action, %{id: actor_id}, target_user_id)
      when action in [:update_user, :delete_user] and is_binary(target_user_id) do
    cond do
      actor_id == target_user_id -> :ok
      Jutsu.RBAC.user_has_role?(actor_id, "admin", "system", nil) -> :ok
      true -> {:error, :unauthorized}
    end
  end

  # User index/create reserved to admins
  def authorize(action, %{id: actor_id}, _params) when action in [:list_users, :create_user] do
    if Jutsu.RBAC.user_has_role?(actor_id, "admin", "system", nil),
      do: :ok,
      else: {:error, :unauthorized}
  end

  # Fallback deny
  def authorize(_action, _actor, _any), do: {:error, :unauthorized}
end
