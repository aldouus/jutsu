defmodule JutsuWeb.TeamMemberController do
  use JutsuWeb, :controller

  alias Jutsu.Accounts
  alias Jutsu.Accounts.TeamMember

  action_fallback JutsuWeb.FallbackController

  def index(conn, _params) do
    team_members = Accounts.list_team_members()
    render(conn, :index, team_members: team_members)
  end

  def create(conn, params) do
    team_member_params = Map.get(params, "team_member", params)

    with {:ok, %TeamMember{} = team_member} <- Accounts.create_team_member(team_member_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/team_members/#{team_member}")
      |> render(:show, team_member: team_member)
    end
  end

  def show(conn, %{"id" => id}) do
    team_member = Accounts.get_team_member!(id)
    render(conn, :show, team_member: team_member)
  end

  def update(conn, %{"id" => id} = params) do
    team_member = Accounts.get_team_member!(id)
    team_member_params = params |> Map.get("team_member", params) |> Map.delete("id")

    with {:ok, %TeamMember{} = team_member} <-
           Accounts.update_team_member(team_member, team_member_params) do
      render(conn, :show, team_member: team_member)
    end
  end

  def delete(conn, %{"id" => id}) do
    team_member = Accounts.get_team_member!(id)

    with {:ok, %TeamMember{}} <- Accounts.delete_team_member(team_member) do
      send_resp(conn, :no_content, "")
    end
  end
end
