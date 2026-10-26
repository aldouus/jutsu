defmodule JutsuWeb.UserRoleControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.RBACFixtures

  @invalid_attrs %{scope_id: nil, scope_type: nil, granted_at: nil}

  defp auth_conn(conn, user) do
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    conn
    |> put_req_header("accept", "application/json")
    |> put_req_header("content-type", "application/json")
    |> put_req_header("authorization", "Bearer #{token}")
  end

  describe "as non-admin" do
    setup %{conn: conn} do
      user = user_fixture()
      role = role_fixture()
      target_user = user_fixture()
      {:ok, conn: auth_conn(conn, user), user: user, role: role, target_user: target_user}
    end

    test "lists user_roles is forbidden", %{conn: conn} do
      conn = get(conn, ~p"/api/user_roles")
      assert json_response(conn, 403)["error"] == "forbidden"
    end

    test "cannot grant a system role", %{conn: conn, user: user, role: role} do
      before = Jutsu.Repo.aggregate(Jutsu.RBAC.UserRole, :count, :id)

      conn =
        post(conn, ~p"/api/user_roles", %{
          user_id: user.id,
          role_id: role.id,
          scope_type: "system",
          granted_at: "2025-09-15T14:08:00.000000Z"
        })

      assert json_response(conn, 403)["error"] == "forbidden"
      assert Jutsu.Repo.aggregate(Jutsu.RBAC.UserRole, :count, :id) == before
    end

    test "cannot delete a user_role", %{conn: conn} do
      user_role = user_role_fixture()
      conn = delete(conn, ~p"/api/user_roles/#{user_role}")
      assert json_response(conn, 403)["error"] == "forbidden"
      assert Jutsu.RBAC.get_user_role!(user_role.id)
    end
  end

  describe "as admin" do
    setup %{conn: conn} do
      user = make_admin(user_fixture())
      role = role_fixture()
      target_user = user_fixture()
      {:ok, conn: auth_conn(conn, user), user: user, role: role, target_user: target_user}
    end

    test "lists all user_roles", %{conn: conn} do
      conn = get(conn, ~p"/api/user_roles")
      assert is_list(json_response(conn, 200)["data"])
    end

    test "creates a user_role", %{conn: conn, role: role, target_user: target_user} do
      conn =
        post(conn, ~p"/api/user_roles", %{
          user_id: target_user.id,
          role_id: role.id,
          scope_type: "system",
          granted_at: "2025-09-15T14:08:00.000000Z"
        })

      assert %{"id" => id} = json_response(conn, 201)["data"]
      conn = get(conn, ~p"/api/user_roles/#{id}")
      assert %{"id" => ^id, "scope_type" => "system"} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/user_roles", @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end
end
