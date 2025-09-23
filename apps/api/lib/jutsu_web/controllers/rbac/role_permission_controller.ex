defmodule JutsuWeb.RolePermissionController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.RBAC
  alias Jutsu.RBAC.RolePermission

  action_fallback JutsuWeb.FallbackController
  plug :authorize_admin when action in [:index, :create, :show, :update, :delete]

  defp authorize_admin(conn, _opts),
    do:
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :admin_only,
        policy: JutsuWeb.Policies.UserPolicy
      )

  tags(["role_permissions"])

  operation(:index,
    summary: "List role permissions",
    responses: %{
      200 => Operation.response("RolePermissions", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, _params) do
    role_permissions = RBAC.list_role_permissions()
    render(conn, :index, role_permissions: role_permissions)
  end

  operation(:create,
    summary: "Create role permission",
    request_body:
      Operation.request_body("RolePermission", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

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

  operation(:show,
    summary: "Get role permission",
    parameters: [id: [in: :path, description: "RolePermission ID", type: :string, required: true]],
    responses: %{
      200 => Operation.response("RolePermission", "application/json", %Schema{type: :object})
    }
  )

  def show(conn, %{"id" => id}) do
    role_permission = RBAC.get_role_permission!(id)
    render(conn, :show, role_permission: role_permission)
  end

  operation(:update,
    summary: "Update role permission",
    parameters: [id: [in: :path, description: "RolePermission ID", type: :string, required: true]],
    request_body:
      Operation.request_body("RolePermission", "application/json", %Schema{type: :object}),
    responses: %{
      200 => Operation.response("RolePermission", "application/json", %Schema{type: :object})
    }
  )

  def update(conn, %{"id" => id} = params) do
    role_permission = RBAC.get_role_permission!(id)
    role_permission_params = params |> Map.get("role_permission", params) |> Map.delete("id")

    with {:ok, %RolePermission{} = role_permission} <-
           RBAC.update_role_permission(role_permission, role_permission_params) do
      render(conn, :show, role_permission: role_permission)
    end
  end

  operation(:delete,
    summary: "Delete role permission",
    parameters: [id: [in: :path, description: "RolePermission ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    role_permission = RBAC.get_role_permission!(id)

    with {:ok, %RolePermission{}} <- RBAC.delete_role_permission(role_permission) do
      send_resp(conn, :no_content, "")
    end
  end
end
