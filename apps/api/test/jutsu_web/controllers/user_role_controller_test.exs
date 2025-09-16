defmodule JutsuWeb.UserRoleControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.RBACFixtures

  alias Jutsu.RBAC.UserRole

  @create_attrs %{
    scope_id: "7488a646-e31f-11e4-aace-600308960662",
    scope_type: "some scope_type",
    granted_at: ~U[2025-09-15 14:08:00.000000Z]
  }
  @update_attrs %{
    scope_id: "7488a646-e31f-11e4-aace-600308960668",
    scope_type: "some updated scope_type",
    granted_at: ~U[2025-09-16 14:08:00.000000Z]
  }
  @invalid_attrs %{scope_id: nil, scope_type: nil, granted_at: nil}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all user_roles", %{conn: conn} do
      conn = get(conn, ~p"/api/user_roles")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create user_role" do
    test "renders user_role when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/user_roles", user_role: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/user_roles/#{id}")

      assert %{
               "id" => ^id,
               "granted_at" => "2025-09-15T14:08:00.000000Z",
               "scope_id" => "7488a646-e31f-11e4-aace-600308960662",
               "scope_type" => "some scope_type"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/user_roles", user_role: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update user_role" do
    setup [:create_user_role]

    test "renders user_role when data is valid", %{conn: conn, user_role: %UserRole{id: id} = user_role} do
      conn = put(conn, ~p"/api/user_roles/#{user_role}", user_role: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/user_roles/#{id}")

      assert %{
               "id" => ^id,
               "granted_at" => "2025-09-16T14:08:00.000000Z",
               "scope_id" => "7488a646-e31f-11e4-aace-600308960668",
               "scope_type" => "some updated scope_type"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, user_role: user_role} do
      conn = put(conn, ~p"/api/user_roles/#{user_role}", user_role: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete user_role" do
    setup [:create_user_role]

    test "deletes chosen user_role", %{conn: conn, user_role: user_role} do
      conn = delete(conn, ~p"/api/user_roles/#{user_role}")
      assert response(conn, 204)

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
