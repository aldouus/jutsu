defmodule JutsuWeb.RolePermissionController do
  use JutsuWeb, :controller

  alias Jutsu.RBAC
  alias Jutsu.RBAC.RolePermission

  action_fallback JutsuWeb.FallbackController

  def index(conn, _params) do
    role_permissions = RBAC.list_role_permissions()
    render(conn, :index, role_permissions: role_permissions)
  end

  def create(conn, params) do
    role_permission_params = Map.get(params, "role_permission", params)

    with {:ok, %RolePermission{} = role_permission} <-
           RBAC.create_role_permission(role_permission_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/role_permissions/#{role_permission}")
      |> render(:show, role_permission: role_permission)
    end
  end

  def show(conn, %{"id" => id}) do
    role_permission = RBAC.get_role_permission!(id)
    render(conn, :show, role_permission: role_permission)
  end

  def update(conn, %{"id" => id} = params) do
    role_permission = RBAC.get_role_permission!(id)
    role_permission_params = params |> Map.get("role_permission", params) |> Map.delete("id")

    with {:ok, %RolePermission{} = role_permission} <-
           RBAC.update_role_permission(role_permission, role_permission_params) do
      render(conn, :show, role_permission: role_permission)
    end
  end

  def delete(conn, %{"id" => id}) do
    role_permission = RBAC.get_role_permission!(id)

    with {:ok, %RolePermission{}} <- RBAC.delete_role_permission(role_permission) do
      send_resp(conn, :no_content, "")
    end
  end
end
