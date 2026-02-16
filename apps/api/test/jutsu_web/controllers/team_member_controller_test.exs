defmodule JutsuWeb.TeamMemberControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures

  alias Jutsu.Accounts.TeamMember

  setup %{conn: conn} do
    user = user_fixture()
    make_admin(user)
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    team = team_fixture()
    target_user = user_fixture()

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token, team: team, target_user: target_user}
  end

  describe "index" do
    test "lists all team_members", %{conn: conn} do
      conn = get(conn, ~p"/api/team_members")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create team_member" do
    test "renders team_member when data is valid", %{conn: conn, team: team, target_user: target_user} do
      create_attrs = %{team_id: team.id, user_id: target_user.id, joined_at: "2025-09-15T14:05:00.000000Z"}
      conn = post(conn, ~p"/api/team_members", create_attrs)
      assert %{"id" => _id, "joined_at" => "2025-09-15T14:05:00.000000Z"} = json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/team_members", %{team_id: nil, user_id: nil, joined_at: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update team_member" do
    setup [:create_team_member]

    test "renders team_member when data is valid", %{conn: conn, team_member: %TeamMember{id: id} = team_member} do
      update_attrs = %{joined_at: "2025-09-16T14:05:00.000000Z"}
      conn = patch(conn, ~p"/api/team_members/#{team_member}", update_attrs)
      assert %{"id" => ^id, "joined_at" => "2025-09-16T14:05:00.000000Z"} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, team_member: team_member} do
      conn = patch(conn, ~p"/api/team_members/#{team_member}", %{joined_at: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete team_member" do
    setup [:create_team_member]

    test "deletes chosen team_member", %{conn: conn, team_member: team_member, token: token} do
      conn = delete(conn, ~p"/api/team_members/#{team_member}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/team_members/#{team_member}")
      end
    end
  end

  defp create_team_member(_) do
    team_member = team_member_fixture()
    %{team_member: team_member}
  end
end
