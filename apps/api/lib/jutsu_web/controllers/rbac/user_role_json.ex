defmodule JutsuWeb.UserRoleJSON do
  alias Jutsu.RBAC.UserRole

  @doc """
  Renders a list of user_roles.
  """
  def index(%{user_roles: user_roles}) do
    %{data: for(user_role <- user_roles, do: data(user_role))}
  end

  @doc """
  Renders a single user_role.
  """
  def show(%{user_role: user_role}) do
    %{data: data(user_role)}
  end

  defp data(%UserRole{} = user_role) do
    %{
      id: user_role.id,
      scope_type: user_role.scope_type,
      scope_id: user_role.scope_id,
      granted_at: user_role.granted_at
    }
  end
end
