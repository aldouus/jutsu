defmodule JutsuWeb.Auth.AuthTokensTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures

  alias Jutsu.Accounts.Auth
  alias JutsuWeb.Auth.Guardian
  alias JutsuWeb.Auth.RuntimeSecrets

  describe "runtime secrets" do
    test "prod refuses a missing or public default jwt secret" do
      assert_raise ArgumentError, fn -> RuntimeSecrets.jwt_secret!(:prod, nil) end
      assert_raise ArgumentError, fn -> RuntimeSecrets.jwt_secret!(:prod, "") end

      assert_raise ArgumentError, fn ->
        RuntimeSecrets.jwt_secret!(:prod, RuntimeSecrets.dev_jwt_secret())
      end
    end

    test "dev keeps working without a jwt secret" do
      assert RuntimeSecrets.jwt_secret!(:dev, nil) == RuntimeSecrets.dev_jwt_secret()
      assert RuntimeSecrets.jwt_secret!(:dev, "real-secret") == "real-secret"
    end

    test "prod refuses an unset webauthn rp" do
      assert_raise ArgumentError, fn -> RuntimeSecrets.webauthn_rp!(:prod, nil, nil) end
      assert_raise ArgumentError, fn -> RuntimeSecrets.webauthn_rp!(:prod, "", "https://x") end

      assert {"example.com", "https://example.com"} =
               RuntimeSecrets.webauthn_rp!(:prod, "example.com", "https://example.com")
    end
  end

  describe "token types" do
    setup %{conn: conn} do
      user = user_fixture()
      {:ok, _user, access, refresh} = Guardian.create_tokens(user)
      {:ok, conn: conn, user: user, access: access, refresh: refresh}
    end

    test "refresh tokens are rejected as api bearers", %{conn: conn, refresh: refresh} do
      conn =
        conn
        |> put_req_header("authorization", "Bearer #{refresh}")
        |> get(~p"/api/auth/me")

      assert json_response(conn, 401)
    end

    test "access tokens still work on the api", %{conn: conn, access: access, user: user} do
      conn =
        conn
        |> put_req_header("authorization", "Bearer #{access}")
        |> get(~p"/api/auth/me")

      assert json_response(conn, 200)["id"] == user.id
    end

    test "refresh endpoint still accepts a refresh token", %{conn: conn, refresh: refresh} do
      conn =
        conn
        |> put_req_header("content-type", "application/json")
        |> post(~p"/api/auth/refresh", %{refresh_token: refresh})

      body = json_response(conn, 200)
      assert is_binary(body["access_token"])
      assert is_binary(body["refresh_token"])
    end

    test "refresh tokens are rejected as git bearers", %{conn: conn, refresh: refresh} do
      conn =
        conn
        |> put_req_header("authorization", "Bearer #{refresh}")
        |> get("/someone/private.git/info/refs", service: "git-upload-pack")

      assert conn.status == 401
    end
  end

  describe "2fa setup and challenges" do
    test "setup does not disable totp without step-up", %{conn: conn} do
      user = user_fixture()
      {:ok, user, secret, _codes, _uri} = Auth.generate_totp_secret(user)
      code = NimbleTOTP.verification_code(Base.decode32!(secret, padding: false))
      {:ok, user} = Auth.enable_totp(user, code)
      assert user.totp_enabled

      {:ok, _user, access, _refresh} = Guardian.create_tokens(user)

      conn =
        conn
        |> put_req_header("authorization", "Bearer #{access}")
        |> post(~p"/api/auth/2fa/setup", %{})

      assert json_response(conn, 403)["error"] == "step_up_required"
      assert Jutsu.Accounts.get_user(user.id).totp_enabled
    end

    test "two parallel 2fa challenge uses give one success" do
      user = user_fixture()
      token = Auth.create_2fa_challenge(user.id)

      results =
        1..2
        |> Enum.map(fn _ ->
          Task.async(fn -> Auth.verify_2fa_challenge(token) end)
        end)
        |> Enum.map(&Task.await/1)

      assert Enum.count(results, &match?({:ok, _}, &1)) == 1
      assert Enum.count(results, &match?({:error, :invalid_challenge}, &1)) == 1
    end
  end
end
