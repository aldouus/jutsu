defmodule JutsuWeb.RoleController do
  use JutsuWeb, :controller
  alias Jutsu.RBAC
  alias Jutsu.RBAC.Role

  action_fallback JutsuWeb.FallbackController

  tags ["roles"]

  operation :index,
    summary: "List role",
    responses: [
      ok: [
        description: "Role",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def index(conn, _params) do
    roles = Jutsu.RBAC.list_roles()
    render(conn, :index, roles: roles)
  end

  operation :create,
    summary: "Create role",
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
    role_params = Map.get(params, "role", params)

    with {:ok, %Jutsu.RBAC.Role{} = role} <- Jutsu.RBAC.create_role(role_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/roles/#{role}")
      |> render(:show, role: role)
    end
  end

  operation :show,
    summary: "Get role",
    parameters: [id: [in: :path, description: "Role ID", schema: %{type: :string}, required: true]],
    responses: [
      ok: [
        description: "Role",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    role = Jutsu.RBAC.get_role!(id)
    render(conn, :show, role: role)
  end

  operation :update,
    summary: "Update role",
    parameters: [id: [in: :path, description: "Role ID", schema: %{type: :string}, required: true]],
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
    role = Jutsu.RBAC.get_role!(id)
    role_params = Map.get(params, "role", params)

    with {:ok, %Jutsu.RBAC.Role{} = role} <-
           Jutsu.RBAC.update_role(role, role_params) do
      render(conn, :show, role: role)
    end
  end

  operation :delete,
    summary: "Delete role",
    parameters: [id: [in: :path, description: "Role ID", schema: %{type: :string}, required: true]],
    responses: [
      no_content: [description: "Deleted"]
    ]

  def delete(conn, %{"id" => id}) do
    role = Jutsu.RBAC.get_role!(id)

    with {:ok, %Jutsu.RBAC.Role{}} <- Jutsu.RBAC.delete_role(role) do
      send_resp(conn, :no_content, "")
    end
  end
end
