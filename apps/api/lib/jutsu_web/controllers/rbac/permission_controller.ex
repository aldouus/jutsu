defmodule JutsuWeb.PermissionController do
  use JutsuWeb, :controller
  alias JutsuWeb.Schemas.RBAC.PermissionSchema
  alias Jutsu.RBAC
  alias Jutsu.RBAC.Permission

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags ["permissions"]

  operation :index,
    operation_id: "list_permissions",
    summary: "List permissions",
    security: [%{"bearer" => []}],
    responses: [
      ok: [
        description: "Permissions",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: %{type: :array, items: PermissionSchema.json_schema()}
              }
            }
          ]
        }
      ]
    ]

  def index(conn, _params) do
    permissions = RBAC.list_permissions()
    render(conn, :index, permissions: permissions)
  end

  operation :create,
    operation_id: "create_permission",
    summary: "Create permission",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              description: %{type: :string}
            },
            required: [:name, :description]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: PermissionSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    permission_params = Map.get(params, "permission", params)

    with {:ok, %Permission{} = permission} <- RBAC.create_permission(permission_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/permissions/#{permission}")
      |> render(:show, permission: permission)
    end
  end

  operation :show,
    operation_id: "get_permission",
    summary: "Get permission",
    security: [%{"bearer" => []}],
    parameters: [
      id: [
        in: :path,
        description: "Permission ID",
        schema: %{type: :string},
        required: true
      ]
    ],
    responses: [
      ok: [
        description: "Permission",
        content: %{"application/json" => [schema: PermissionSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    permission = RBAC.get_permission!(id)
    render(conn, :show, permission: permission)
  end

  operation :update,
    operation_id: "update_permission",
    summary: "Update permission",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "Permission ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              description: %{type: :string}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Updated",
        content: %{"application/json" => [schema: PermissionSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    permission = RBAC.get_permission!(id)
    permission_params = Map.get(params, "permission", params)

    with {:ok, %Permission{} = permission} <-
           RBAC.update_permission(permission, permission_params) do
      render(conn, :show, permission: permission)
    end
  end

  operation :delete,
    operation_id: "delete_permission",
    summary: "Delete permission",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "Permission ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "Deleted"]
    ]

  def delete(conn, %{"id" => id}) do
    permission = RBAC.get_permission!(id)

    with {:ok, %Permission{}} <- RBAC.delete_permission(permission) do
      send_resp(conn, :no_content, "")
    end
  end
end
