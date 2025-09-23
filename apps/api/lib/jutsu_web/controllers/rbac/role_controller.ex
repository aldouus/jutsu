defmodule JutsuWeb.RoleController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.Operation
  alias OpenApiSpex.Schema

  alias Jutsu.RBAC
  alias Jutsu.RBAC.Role

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags(["roles"])

  operation(:index,
    summary: "List roles",
    responses: %{200 => Operation.response("Roles", "application/json", %Schema{type: :object})}
  )

  def index(conn, _params) do
    roles = RBAC.list_roles()
    render(conn, :index, roles: roles)
  end

  operation(:create,
    summary: "Create role",
    request_body: Operation.request_body("Role", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    role_params = Map.get(params, "role", params)

    with {:ok, %Role{} = role} <- RBAC.create_role(role_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/roles/#{role}")
      |> render(:show, role: role)
    end
  end

  operation(:show,
    summary: "Get role",
    parameters: [id: [in: :path, description: "Role ID", type: :string, required: true]],
    responses: %{200 => Operation.response("Role", "application/json", %Schema{type: :object})}
  )

  def show(conn, %{"id" => id}) do
    role = RBAC.get_role!(id)
    render(conn, :show, role: role)
  end

  operation(:update,
    summary: "Update role",
    parameters: [id: [in: :path, description: "Role ID", type: :string, required: true]],
    request_body: Operation.request_body("Role", "application/json", %Schema{type: :object}),
    responses: %{200 => Operation.response("Role", "application/json", %Schema{type: :object})}
  )

  def update(conn, %{"id" => id} = params) do
    role = RBAC.get_role!(id)
    role_params = params |> Map.get("role", params) |> Map.delete("id")

    with {:ok, %Role{} = role} <- RBAC.update_role(role, role_params) do
      render(conn, :show, role: role)
    end
  end

  operation(:delete,
    summary: "Delete role",
    parameters: [id: [in: :path, description: "Role ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    role = RBAC.get_role!(id)

    with {:ok, %Role{}} <- RBAC.delete_role(role) do
      send_resp(conn, :no_content, "")
    end
  end
end
