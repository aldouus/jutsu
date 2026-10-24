defmodule JutsuWeb.RoleControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.RBACFixtures

  alias Jutsu.RBAC.Role

  @create_attrs %{
    name: "test-role",
    scope: "system",
    description: "test role"
  }
  @invalid_attrs %{name: nil, scope: nil, description: nil}

  defp auth_conn(conn, user) do
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    conn
    |> put_req_header("accept", "application/json")
    |> put_req_header("content-type", "application/json")
    |> put_req_header("authorization", "Bearer #{token}")
  end

  describe "as non-admin" do
    setup %{conn: conn} do
      {:ok, conn: auth_conn(conn, user_fixture())}
    end

    test "lists roles is forbidden", %{conn: conn} do
      conn = get(conn, ~p"/api/roles")
      assert json_response(conn, 403)["error"] == "forbidden"
    end

    test "create is forbidden and writes nothing", %{conn: conn} do
      before = Jutsu.Repo.aggregate(Role, :count, :id)
      conn = post(conn, ~p"/api/roles", @create_attrs)
      assert json_response(conn, 403)["error"] == "forbidden"
      assert Jutsu.Repo.aggregate(Role, :count, :id) == before
    end
  end

  describe "as admin" do
    setup %{conn: conn} do
      {:ok, conn: auth_conn(conn, make_admin(user_fixture()))}
    end

    test "lists all roles", %{conn: conn} do
      conn = get(conn, ~p"/api/roles")
      assert is_list(json_response(conn, 200)["data"])
    end

    test "creates a role", %{conn: conn} do
      conn = post(conn, ~p"/api/roles", @create_attrs)
      assert %{"id" => id, "name" => "test-role"} = json_response(conn, 201)["data"]
      conn = get(conn, ~p"/api/roles/#{id}")
      assert %{"id" => ^id} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/roles", @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end
end
