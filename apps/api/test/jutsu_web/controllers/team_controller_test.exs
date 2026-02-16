defmodule JutsuWeb.TeamControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures

  alias Jutsu.Accounts.Team

  @create_attrs %{
    name: "some name",
    slug: "some-slug",
    email: "team@example.com"
  }
  @update_attrs %{
    name: "some updated name",
    slug: "some-updated-slug",
    email: "updated-team@example.com"
  }
  @invalid_attrs %{name: nil, slug: nil, email: nil}

  setup %{conn: conn} do
    user = user_fixture()
    make_admin(user)
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token}
  end

  describe "index" do
    test "lists all teams", %{conn: conn} do
      conn = get(conn, ~p"/api/teams")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create team" do
    test "renders team when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/teams", @create_attrs)
      assert %{"id" => _id, "name" => "some name", "slug" => "some-slug", "email" => "team@example.com"} = json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/teams", @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update team" do
    setup [:create_team]

    test "renders team when data is valid", %{conn: conn, team: %Team{id: id} = team} do
      conn = patch(conn, ~p"/api/teams/#{team}", @update_attrs)
      assert %{"id" => ^id, "name" => "some updated name", "slug" => "some-updated-slug", "email" => "updated-team@example.com"} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, team: team} do
      conn = patch(conn, ~p"/api/teams/#{team}", @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete team" do
    setup [:create_team]

    test "deletes chosen team", %{conn: conn, team: team, token: token} do
      conn = delete(conn, ~p"/api/teams/#{team}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/teams/#{team}")
      end
    end
  end

  defp create_team(_) do
    team = team_fixture()
    %{team: team}
  end
end
