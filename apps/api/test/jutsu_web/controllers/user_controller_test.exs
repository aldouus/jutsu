defmodule JutsuWeb.UserControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures

  @create_attrs %{
    first_name: "Test",
    last_name: "User",
    username: "testuser",
    email: "test@example.com",
    password: "Tr0ub4dor&3xmpl"
  }
  @update_attrs %{
    first_name: "Updated",
    last_name: "Name"
  }
  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "show_public_by_id" do
    test "returns public user profile without authentication", %{conn: conn} do
      user = user_fixture()
      conn = get(conn, ~p"/api/users/#{user.id}")

      assert %{
               "id" => id,
               "username" => _,
               "first_name" => _,
               "last_name" => _
             } = json_response(conn, 200)["data"]

      assert id == user.id

      # Should NOT include sensitive fields
      refute Map.has_key?(json_response(conn, 200)["data"], "email")
      refute Map.has_key?(json_response(conn, 200)["data"], "hashed_password")
    end

    test "returns 404 for non-existent user", %{conn: conn} do
      conn = get(conn, ~p"/api/users/#{Ecto.UUID.generate()}")
      assert json_response(conn, 404)
    end
  end

  describe "show_by_username" do
    test "returns public user profile by username without authentication", %{conn: conn} do
      user = user_fixture()
      conn = get(conn, ~p"/api/users/username/#{user.username}")

      assert %{
               "id" => id,
               "username" => username
             } = json_response(conn, 200)["data"]

      assert id == user.id
      assert username == user.username

      # Should NOT include sensitive fields
      refute Map.has_key?(json_response(conn, 200)["data"], "email")
      refute Map.has_key?(json_response(conn, 200)["data"], "hashed_password")
    end

    test "returns 404 for non-existent username", %{conn: conn} do
      conn = get(conn, ~p"/api/users/username/nonexistent")
      assert json_response(conn, 404)
    end
  end

  describe "index (protected)" do
    test "requires authentication", %{conn: conn} do
      conn = get(conn, ~p"/api/users")
      assert json_response(conn, 401)["error"] == "unauthorized"
    end
  end

  describe "create user (protected)" do
    test "requires authentication", %{conn: conn} do
      conn = post(conn, ~p"/api/users", @create_attrs)
      assert json_response(conn, 401)["error"] == "unauthorized"
    end
  end

  describe "update user (protected)" do
    setup [:create_user]

    test "requires authentication", %{conn: conn, user: user} do
      conn = patch(conn, ~p"/api/users/#{user}", @update_attrs)
      assert json_response(conn, 401)["error"] == "unauthorized"
    end
  end

  describe "delete user (protected)" do
    setup [:create_user]

    test "requires authentication", %{conn: conn, user: user} do
      conn = delete(conn, ~p"/api/users/#{user}")
      assert json_response(conn, 401)["error"] == "unauthorized"
    end

    test "non-self delete is forbidden and the target can still log in", %{conn: conn, user: bob} do
      alice = user_fixture()
      {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(alice)

      conn =
        conn
        |> put_req_header("authorization", "Bearer #{token}")
        |> delete(~p"/api/users/#{bob}")

      assert json_response(conn, 403)["error"] == "forbidden"
      assert Jutsu.Accounts.get_user(bob.id)
    end

    test "self delete succeeds", %{conn: conn} do
      alice = user_fixture()
      {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(alice)

      conn =
        conn
        |> put_req_header("authorization", "Bearer #{token}")
        |> delete(~p"/api/users/#{alice}")

      assert response(conn, 204)
      refute Jutsu.Accounts.get_user(alice.id)
    end

    test "admin can delete another user", %{conn: conn, user: bob} do
      admin = make_admin(user_fixture())
      {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(admin)

      conn =
        conn
        |> put_req_header("authorization", "Bearer #{token}")
        |> delete(~p"/api/users/#{bob}")

      assert response(conn, 204)
      refute Jutsu.Accounts.get_user(bob.id)
    end
  end

  defp create_user(_) do
    user = user_fixture()
    %{user: user}
  end
end
