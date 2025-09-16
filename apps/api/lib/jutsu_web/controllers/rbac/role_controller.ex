defmodule JutsuWeb.RoleController do
  use JutsuWeb, :controller

  alias Jutsu.RBAC
  alias Jutsu.RBAC.Role

  action_fallback JutsuWeb.FallbackController

  def index(conn, _params) do
    roles = RBAC.list_roles()
    render(conn, :index, roles: roles)
  end

  def create(conn, params) do
    role_params = Map.get(params, "role", params)

    with {:ok, %Role{} = role} <- RBAC.create_role(role_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/roles/#{role}")
      |> render(:show, role: role)
    end
  end

  def show(conn, %{"id" => id}) do
    role = RBAC.get_role!(id)
    render(conn, :show, role: role)
  end

  def update(conn, %{"id" => id} = params) do
    role = RBAC.get_role!(id)
    role_params = params |> Map.get("role", params) |> Map.delete("id")

    with {:ok, %Role{} = role} <- RBAC.update_role(role, role_params) do
      render(conn, :show, role: role)
    end
  end

  def delete(conn, %{"id" => id}) do
    role = RBAC.get_role!(id)

    with {:ok, %Role{}} <- RBAC.delete_role(role) do
      send_resp(conn, :no_content, "")
    end
  end
end
