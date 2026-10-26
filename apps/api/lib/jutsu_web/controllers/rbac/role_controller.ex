defmodule JutsuWeb.RoleController do
  use JutsuWeb, :controller
  alias JutsuWeb.Schemas.RBAC.RoleSchema
  alias Jutsu.RBAC
  alias Jutsu.RBAC.Role

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin

  tags ["roles"]

  operation :index,
    operation_id: "list_roles",
    summary: "List role",
    responses: [
      ok: [
        description: "Role",
        content: %{
          "application/json" => [schema: %{type: :array, items: RoleSchema.json_schema()}]
        }
      ]
    ]

  def index(conn, _params) do
    roles = RBAC.list_roles()
    render(conn, :index, roles: roles)
  end

  operation :create,
    operation_id: "create_role",
    summary: "Create role",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              scope: %{type: :string},
              description: %{type: :string}
            },
            required: [:name, :scope, :description]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: RoleSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    role_params = Map.get(params, "role", params)

    with {:ok, %Role{} = role} <- RBAC.create_role(role_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/roles/#{role}")
      |> render(:show, role: role)
    end
  end

  operation :show,
    operation_id: "get_role",
    summary: "Get role",
    parameters: [
      id: [in: :path, description: "Role ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Role",
        content: %{"application/json" => [schema: RoleSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    role = RBAC.get_role!(id)
    render(conn, :show, role: role)
  end

  operation :update,
    operation_id: "update_role",
    summary: "Update role",
    parameters: [
      id: [in: :path, description: "Role ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              scope: %{type: :string},
              description: %{type: :string}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Updated",
        content: %{"application/json" => [schema: RoleSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    role = RBAC.get_role!(id)
    role_params = Map.get(params, "role", params)

    with {:ok, %Role{} = role} <-
           RBAC.update_role(role, role_params) do
      render(conn, :show, role: role)
    end
  end

  operation :delete,
    operation_id: "delete_role",
    summary: "Delete role",
    parameters: [
      id: [in: :path, description: "Role ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "Deleted"]
    ]

  def delete(conn, %{"id" => id}) do
    role = RBAC.get_role!(id)

    with {:ok, %Role{}} <- RBAC.delete_role(role) do
      send_resp(conn, :no_content, "")
    end
  end
end
