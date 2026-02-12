defmodule JutsuWeb.Policies.UserPreferencePolicy do
  @behaviour Bodyguard.Policy

  def authorize(:manage_preferences, %{id: actor_id}, target_user_id)
      when is_binary(target_user_id) do
    if actor_id == target_user_id,
      do: :ok,
      else: {:error, :unauthorized}
  end

  def authorize(_action, _actor, _any), do: {:error, :unauthorized}
end
