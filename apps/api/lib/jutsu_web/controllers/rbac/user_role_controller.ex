defmodule JutsuWeb.UserRoleController do
  use JutsuWeb, :controller
  alias Jutsu.RBAC
  alias Jutsu.RBAC.UserRole

  action_fallback JutsuWeb.FallbackController

  tags ["user_roles"]

  operation :index,
    summary: "List user_role",
    responses: [
      ok: [
        description: "User_role",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def index(conn, _params) do
    user_roles = Jutsu.RBAC.list_user_roles()
    render(conn, :index, user_roles: user_roles)
  end

  operation :create,
    summary: "Create user role",
    request_body: [
      required: true,
      content: %{"application/json" => [schema: %{type: :object}]}
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def create(conn, params) do
    user_role_params = Map.get(params, "user_role", params)

    with {:ok, %Jutsu.RBAC.UserRole{} = user_role} <- Jutsu.RBAC.create_user_role(user_role_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/user_roles/#{user_role}")
      |> render(:show, user_role: user_role)
    end
  end

  operation :show,
    summary: "Get user role",
    parameters: [id: [in: :path, description: "User_role ID", schema: %{type: :string}, required: true]],
    responses: [
      ok: [
        description: "User_role",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    user_role = Jutsu.RBAC.get_user_role!(id)
    render(conn, :show, user_role: user_role)
  end

  operation :update,
    summary: "Update user role",
    parameters: [id: [in: :path, description: "User_role ID", schema: %{type: :string}, required: true]],
    request_body: [
      required: true,
      content: %{"application/json" => [schema: %{type: :object}]}
    ],
    responses: [
      ok: [
        description: "Updated",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    user_role = Jutsu.RBAC.get_user_role!(id)
    user_role_params = Map.get(params, "user_role", params)

    with {:ok, %Jutsu.RBAC.UserRole{} = user_role} <-
           Jutsu.RBAC.update_user_role(user_role, user_role_params) do
      render(conn, :show, user_role: user_role)
    end
  end

  operation :delete,
    summary: "Delete user role",
    parameters: [id: [in: :path, description: "User_role ID", schema: %{type: :string}, required: true]],
    responses: [
      no_content: [description: "Deleted"]
    ]

  def delete(conn, %{"id" => id}) do
    user_role = Jutsu.RBAC.get_user_role!(id)

    with {:ok, %Jutsu.RBAC.UserRole{}} <- Jutsu.RBAC.delete_user_role(user_role) do
      send_resp(conn, :no_content, "")
    end
  end
end
