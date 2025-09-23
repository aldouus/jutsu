defmodule JutsuWeb.UserRoleController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.RBAC
  alias Jutsu.RBAC.UserRole

  action_fallback JutsuWeb.FallbackController
  plug :authorize_admin when action in [:index, :create, :show, :update, :delete]

  defp authorize_admin(conn, _opts),
    do:
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :admin_only,
        policy: JutsuWeb.Policies.UserPolicy
      )

  tags(["user_roles"])

  operation(:index,
    summary: "List user roles",
    responses: %{
      200 => Operation.response("UserRoles", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, _params) do
    user_roles = RBAC.list_user_roles()
    render(conn, :index, user_roles: user_roles)
  end

  operation(:create,
    summary: "Create user role",
    request_body: Operation.request_body("UserRole", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    user_role_params = Map.get(params, "user_role", params)

    with {:ok, %UserRole{} = user_role} <- RBAC.create_user_role(user_role_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/user_roles/#{user_role}")
      |> render(:show, user_role: user_role)
    end
  end

  operation(:show,
    summary: "Get user role",
    parameters: [id: [in: :path, description: "UserRole ID", type: :string, required: true]],
    responses: %{
      200 => Operation.response("UserRole", "application/json", %Schema{type: :object})
    }
  )

  def show(conn, %{"id" => id}) do
    user_role = RBAC.get_user_role!(id)
    render(conn, :show, user_role: user_role)
  end

  operation(:update,
    summary: "Update user role",
    parameters: [id: [in: :path, description: "UserRole ID", type: :string, required: true]],
    request_body: Operation.request_body("UserRole", "application/json", %Schema{type: :object}),
    responses: %{
      200 => Operation.response("UserRole", "application/json", %Schema{type: :object})
    }
  )

  def update(conn, %{"id" => id} = params) do
    user_role = RBAC.get_user_role!(id)
    user_role_params = params |> Map.get("user_role", params) |> Map.delete("id")

    with {:ok, %UserRole{} = user_role} <- RBAC.update_user_role(user_role, user_role_params) do
      render(conn, :show, user_role: user_role)
    end
  end

  operation(:delete,
    summary: "Delete user role",
    parameters: [id: [in: :path, description: "UserRole ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    user_role = RBAC.get_user_role!(id)

    with {:ok, %UserRole{}} <- RBAC.delete_user_role(user_role) do
      send_resp(conn, :no_content, "")
    end
  end
end
