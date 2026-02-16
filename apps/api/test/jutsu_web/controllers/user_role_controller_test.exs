defmodule JutsuWeb.UserRoleControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.RBACFixtures

  @update_attrs %{
    scope_id: "7488a646-e31f-11e4-aace-600308960668",
    scope_type: "repo",
    granted_at: "2025-09-16T14:08:00.000000Z"
  }
  @invalid_attrs %{scope_id: nil, scope_type: nil, granted_at: nil}

  setup %{conn: conn} do
    user = user_fixture()
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    role = role_fixture()
    target_user = user_fixture()

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token, role: role, target_user: target_user}
  end

  describe "index" do
    test "lists all user_roles", %{conn: conn} do
      conn = get(conn, ~p"/api/user_roles")
      assert is_list(json_response(conn, 200)["data"])
    end
  end

  describe "create user_role" do
    test "renders user_role when data is valid", %{conn: conn, role: role, target_user: target_user} do
      create_attrs = %{
        user_id: target_user.id,
        role_id: role.id,
        scope_type: "system",
        scope_id: "7488a646-e31f-11e4-aace-600308960662",
        granted_at: "2025-09-15T14:08:00.000000Z"
      }

      conn = post(conn, ~p"/api/user_roles", create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/user_roles/#{id}")

      assert %{
               "id" => ^id,
               "granted_at" => "2025-09-15T14:08:00.000000Z",
               "scope_id" => "7488a646-e31f-11e4-aace-600308960662",
               "scope_type" => "system"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/user_roles", @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update user_role" do
    setup [:create_user_role]

    test "renders user_role when data is valid", %{conn: conn, user_role: %{id: id} = user_role} do
      conn = patch(conn, ~p"/api/user_roles/#{user_role}", @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/user_roles/#{id}")

      assert %{
               "id" => ^id,
               "granted_at" => "2025-09-16T14:08:00.000000Z",
               "scope_id" => "7488a646-e31f-11e4-aace-600308960668",
               "scope_type" => "repo"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, user_role: user_role} do
      conn = patch(conn, ~p"/api/user_roles/#{user_role}", @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete user_role" do
    setup [:create_user_role]

    test "deletes chosen user_role", %{conn: conn, user_role: user_role, token: token} do
      conn = delete(conn, ~p"/api/user_roles/#{user_role}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/user_roles/#{user_role}")
      end
    end
  end

  defp create_user_role(_) do
    user_role = user_role_fixture()
    %{user_role: user_role}
  end
end
