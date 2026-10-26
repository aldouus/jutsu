defmodule JutsuWeb.UserRoleController do
  use JutsuWeb, :controller
  alias JutsuWeb.Schemas.RBAC.UserRoleSchema
  alias Jutsu.RBAC
  alias Jutsu.RBAC.UserRole

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin

  tags ["user_roles"]

  operation :index,
    operation_id: "list_user_roles",
    summary: "List user_role",
    responses: [
      ok: [
        description: "User_role",
        content: %{
          "application/json" => [schema: %{type: :array, items: UserRoleSchema.json_schema()}]
        }
      ]
    ]

  def index(conn, _params) do
    user_roles = RBAC.list_user_roles()
    render(conn, :index, user_roles: user_roles)
  end

  operation :create,
    operation_id: "create_user_role",
    summary: "Create user role",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              scope_type: %{type: :string},
              scope_id: %{type: :string, format: :uuid},
              granted_at: %{type: :string, format: :"date-time"},
              user_id: %{type: :string, format: :uuid},
              role_id: %{type: :string, format: :uuid},
              granted_by: %{type: :string, format: :uuid}
            },
            required: [:scope_type, :granted_at, :user_id, :role_id]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: UserRoleSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    user_role_params = Map.get(params, "user_role", params)

    with {:ok, %UserRole{} = user_role} <-
           RBAC.create_user_role(user_role_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/user_roles/#{user_role}")
      |> render(:show, user_role: user_role)
    end
  end

  operation :show,
    operation_id: "get_user_role",
    summary: "Get user role",
    parameters: [
      id: [in: :path, description: "User_role ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "User_role",
        content: %{"application/json" => [schema: UserRoleSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    user_role = RBAC.get_user_role!(id)
    render(conn, :show, user_role: user_role)
  end

  operation :update,
    operation_id: "update_user_role",
    summary: "Update user role",
    parameters: [
      id: [in: :path, description: "User_role ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              scope_type: %{type: :string},
              scope_id: %{type: :string, format: :uuid},
              granted_at: %{type: :string, format: :"date-time"},
              user_id: %{type: :string, format: :uuid},
              role_id: %{type: :string, format: :uuid},
              granted_by: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Updated",
        content: %{"application/json" => [schema: UserRoleSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    user_role = RBAC.get_user_role!(id)
    user_role_params = Map.get(params, "user_role", params)

    with {:ok, %UserRole{} = user_role} <-
           RBAC.update_user_role(user_role, user_role_params) do
      render(conn, :show, user_role: user_role)
    end
  end

  operation :delete,
    operation_id: "delete_user_role",
    summary: "Delete user role",
    parameters: [
      id: [in: :path, description: "User_role ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "Deleted"]
    ]

  def delete(conn, %{"id" => id}) do
    user_role = RBAC.get_user_role!(id)

    with {:ok, %UserRole{}} <- RBAC.delete_user_role(user_role) do
      send_resp(conn, :no_content, "")
    end
  end
end
