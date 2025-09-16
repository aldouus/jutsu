defmodule JutsuWeb.UserRoleController do
  use JutsuWeb, :controller

  alias Jutsu.RBAC
  alias Jutsu.RBAC.UserRole

  action_fallback JutsuWeb.FallbackController

  def index(conn, _params) do
    user_roles = RBAC.list_user_roles()
    render(conn, :index, user_roles: user_roles)
  end

  def create(conn, params) do
    user_role_params = Map.get(params, "user_role", params)

    with {:ok, %UserRole{} = user_role} <- RBAC.create_user_role(user_role_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/user_roles/#{user_role}")
      |> render(:show, user_role: user_role)
    end
  end

  def show(conn, %{"id" => id}) do
    user_role = RBAC.get_user_role!(id)
    render(conn, :show, user_role: user_role)
  end

  def update(conn, %{"id" => id} = params) do
    user_role = RBAC.get_user_role!(id)
    user_role_params = params |> Map.get("user_role", params) |> Map.delete("id")

    with {:ok, %UserRole{} = user_role} <- RBAC.update_user_role(user_role, user_role_params) do
      render(conn, :show, user_role: user_role)
    end
  end

  def delete(conn, %{"id" => id}) do
    user_role = RBAC.get_user_role!(id)

    with {:ok, %UserRole{}} <- RBAC.delete_user_role(user_role) do
      send_resp(conn, :no_content, "")
    end
  end
end
