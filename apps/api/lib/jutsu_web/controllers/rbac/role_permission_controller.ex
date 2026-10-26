defmodule JutsuWeb.RolePermissionController do
  use JutsuWeb, :controller
  alias JutsuWeb.Schemas.RBAC.RolePermissionSchema
  alias Jutsu.RBAC
  alias Jutsu.RBAC.RolePermission

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin

  tags ["role_permissions"]

  operation :index,
    operation_id: "list_role_permissions",
    summary: "List role_permission",
    responses: [
      ok: [
        description: "Role_permission",
        content: %{
          "application/json" => [
            schema: %{type: :array, items: RolePermissionSchema.json_schema()}
          ]
        }
      ]
    ]

  def index(conn, _params) do
    role_permissions = RBAC.list_role_permissions()
    render(conn, :index, role_permissions: role_permissions)
  end

  operation :create,
    operation_id: "create_role_permission",
    summary: "Create role permission",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              role_id: %{type: :string, format: :uuid},
              permission_id: %{type: :string, format: :uuid}
            },
            required: [:role_id, :permission_id]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: RolePermissionSchema.json_schema()]}
      ]
    ]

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

  operation :show,
    operation_id: "get_role_permission",
    summary: "Get role permission",
    parameters: [
      id: [in: :path, description: "Role_permission ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Role_permission",
        content: %{"application/json" => [schema: RolePermissionSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    role_permission = RBAC.get_role_permission!(id)
    render(conn, :show, role_permission: role_permission)
  end

  operation :update,
    operation_id: "update_role_permission",
    summary: "Update role permission",
    parameters: [
      id: [in: :path, description: "Role_permission ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              role_id: %{type: :string, format: :uuid},
              permission_id: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Updated",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    role_permission = RBAC.get_role_permission!(id)
    role_permission_params = Map.get(params, "role_permission", params)

    with {:ok, %RolePermission{} = role_permission} <-
           RBAC.update_role_permission(role_permission, role_permission_params) do
      render(conn, :show, role_permission: role_permission)
    end
  end

  operation :delete,
    operation_id: "delete_role_permission",
    summary: "Delete role permission",
    parameters: [
      id: [in: :path, description: "Role_permission ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "Deleted"]
    ]

  def delete(conn, %{"id" => id}) do
    role_permission = RBAC.get_role_permission!(id)

    with {:ok, %RolePermission{}} <- RBAC.delete_role_permission(role_permission) do
      send_resp(conn, :no_content, "")
    end
  end
end
