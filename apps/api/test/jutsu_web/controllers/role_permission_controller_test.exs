defmodule JutsuWeb.RolePermissionControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.RBACFixtures

  @invalid_attrs %{role_id: nil, permission_id: nil}

  setup %{conn: conn} do
    user = make_admin(user_fixture())
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    role = role_fixture()
    permission = permission_fixture()

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token, role: role, permission: permission}
  end

  describe "index" do
    test "lists all role_permissions", %{conn: conn} do
      conn = get(conn, ~p"/api/role_permissions")
      assert is_list(json_response(conn, 200)["data"])
    end
  end

  describe "create role_permission" do
    test "renders role_permission when data is valid", %{
      conn: conn,
      role: role,
      permission: permission
    } do
      create_attrs = %{role_id: role.id, permission_id: permission.id}
      conn = post(conn, ~p"/api/role_permissions", create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/role_permissions/#{id}")

      assert %{
               "id" => ^id
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/role_permissions", @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update role_permission" do
    setup [:create_role_permission]

    test "renders role_permission when data is valid", %{
      conn: conn,
      role_permission: role_permission
    } do
      new_role = role_fixture()
      new_permission = permission_fixture()
      update_attrs = %{role_id: new_role.id, permission_id: new_permission.id}

      conn = patch(conn, ~p"/api/role_permissions/#{role_permission}", update_attrs)
      assert %{"id" => _id} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, role_permission: role_permission} do
      conn = patch(conn, ~p"/api/role_permissions/#{role_permission}", @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete role_permission" do
    setup [:create_role_permission]

    test "deletes chosen role_permission", %{
      conn: conn,
      role_permission: role_permission,
      token: token
    } do
      conn = delete(conn, ~p"/api/role_permissions/#{role_permission}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/role_permissions/#{role_permission}")
      end
    end
  end

  defp create_role_permission(_) do
    role_permission = role_permission_fixture()
    %{role_permission: role_permission}
  end
end
