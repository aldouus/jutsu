defmodule JutsuWeb.PermissionController do
  use JutsuWeb, :controller

  alias Jutsu.RBAC
  alias Jutsu.RBAC.Permission

  action_fallback JutsuWeb.FallbackController

  def index(conn, _params) do
    permissions = RBAC.list_permissions()
    render(conn, :index, permissions: permissions)
  end

  def create(conn, params) do
    permission_params = Map.get(params, "permission", params)

    with {:ok, %Permission{} = permission} <- RBAC.create_permission(permission_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/permissions/#{permission}")
      |> render(:show, permission: permission)
    end
  end

  def show(conn, %{"id" => id}) do
    permission = RBAC.get_permission!(id)
    render(conn, :show, permission: permission)
  end

  def update(conn, %{"id" => id} = params) do
    permission = RBAC.get_permission!(id)
    permission_params = params |> Map.get("permission", params) |> Map.delete("id")

    with {:ok, %Permission{} = permission} <-
           RBAC.update_permission(permission, permission_params) do
      render(conn, :show, permission: permission)
    end
  end

  def delete(conn, %{"id" => id}) do
    permission = RBAC.get_permission!(id)

    with {:ok, %Permission{}} <- RBAC.delete_permission(permission) do
      send_resp(conn, :no_content, "")
    end
  end
end
