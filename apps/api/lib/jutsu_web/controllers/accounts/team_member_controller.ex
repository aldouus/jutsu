defmodule JutsuWeb.TeamMemberController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Accounts
  alias Jutsu.Accounts.TeamMember

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags(["team_members"])

  operation(:index,
    summary: "List team members",
    responses: %{
      200 => Operation.response("TeamMembers", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, _params) do
    team_members = Accounts.list_team_members()
    render(conn, :index, team_members: team_members)
  end

  operation(:create,
    summary: "Create team member",
    request_body:
      Operation.request_body("TeamMember", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    team_member_params = Map.get(params, "team_member", params)

    with {:ok, %TeamMember{} = team_member} <- Accounts.create_team_member(team_member_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/team_members/#{team_member}")
      |> render(:show, team_member: team_member)
    end
  end

  operation(:show,
    summary: "Get team member",
    parameters: [id: [in: :path, description: "TeamMember ID", type: :string, required: true]],
    responses: %{
      200 => Operation.response("TeamMember", "application/json", %Schema{type: :object})
    }
  )

  def show(conn, %{"id" => id}) do
    team_member = Accounts.get_team_member!(id)
    render(conn, :show, team_member: team_member)
  end

  operation(:update,
    summary: "Update team member",
    parameters: [id: [in: :path, description: "TeamMember ID", type: :string, required: true]],
    request_body:
      Operation.request_body("TeamMember", "application/json", %Schema{type: :object}),
    responses: %{
      200 => Operation.response("TeamMember", "application/json", %Schema{type: :object})
    }
  )

  def update(conn, %{"id" => id} = params) do
    team_member = Accounts.get_team_member!(id)
    team_member_params = params |> Map.get("team_member", params) |> Map.delete("id")

    with {:ok, %TeamMember{} = team_member} <-
           Accounts.update_team_member(team_member, team_member_params) do
      render(conn, :show, team_member: team_member)
    end
  end

  operation(:delete,
    summary: "Delete team member",
    parameters: [id: [in: :path, description: "TeamMember ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    team_member = Accounts.get_team_member!(id)

    with {:ok, %TeamMember{}} <- Accounts.delete_team_member(team_member) do
      send_resp(conn, :no_content, "")
    end
  end
end
