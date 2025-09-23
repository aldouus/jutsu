defmodule JutsuWeb.TeamController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Accounts
  alias Jutsu.Accounts.Team

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags(["teams"])

  operation(:index,
    summary: "List teams",
    responses: %{200 => Operation.response("Teams", "application/json", %Schema{type: :object})}
  )

  def index(conn, params) do
    %{entries: teams, next_cursor: next} = Accounts.list_teams_paginated(params)
    render(conn, :index, teams: teams, next_cursor: next)
  end

  operation(:create,
    summary: "Create team",
    request_body: Operation.request_body("Team", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    team_params = Map.get(params, "team", params)

    with {:ok, %Team{} = team} <- Accounts.create_team(team_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/teams/#{team}")
      |> render(:show, team: team)
    end
  end

  operation(:show,
    summary: "Get team",
    parameters: [id: [in: :path, description: "Team ID", type: :string, required: true]],
    responses: %{200 => Operation.response("Team", "application/json", %Schema{type: :object})}
  )

  def show(conn, %{"id" => id}) do
    team = Accounts.get_team!(id)
    render(conn, :show, team: team)
  end

  operation(:update,
    summary: "Update team",
    parameters: [id: [in: :path, description: "Team ID", type: :string, required: true]],
    request_body: Operation.request_body("Team", "application/json", %Schema{type: :object}),
    responses: %{200 => Operation.response("Team", "application/json", %Schema{type: :object})}
  )

  def update(conn, %{"id" => id} = params) do
    team = Accounts.get_team!(id)
    team_params = params |> Map.get("team", params) |> Map.delete("id")

    with {:ok, %Team{} = team} <- Accounts.update_team(team, team_params) do
      render(conn, :show, team: team)
    end
  end

  operation(:delete,
    summary: "Delete team",
    parameters: [id: [in: :path, description: "Team ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    team = Accounts.get_team!(id)

    with {:ok, %Team{}} <- Accounts.delete_team(team) do
      send_resp(conn, :no_content, "")
    end
  end
end
