defmodule JutsuWeb.Auth.AuthTokensTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures

  alias Jutsu.Accounts.Auth
  alias Jutsu.Repo
  alias JutsuWeb.Auth.Guardian

  test "logout revokes access and refresh tokens", %{conn: conn} do
    user = user_fixture()
    {:ok, _user, access, refresh} = Guardian.create_tokens(user)

    logout_conn =
      conn
      |> put_req_header("authorization", "Bearer #{access}")
      |> put_req_cookie("refresh_token", refresh)
      |> post(~p"/api/auth/logout")

    assert json_response(logout_conn, 200)["message"] == "logged_out"

    me_conn =
      build_conn()
      |> put_req_header("authorization", "Bearer #{access}")
      |> get(~p"/api/auth/me")

    assert json_response(me_conn, 401)

    refresh_conn =
      build_conn()
      |> put_req_header("content-type", "application/json")
      |> post(~p"/api/auth/refresh", %{refresh_token: refresh})

    assert json_response(refresh_conn, 401)
  end

  test "concurrent refresh of one token yields a single session" do
    user = user_fixture()
    {:ok, _user, _access, refresh} = Guardian.create_tokens(user)

    results =
      1..8
      |> Enum.map(fn _ ->
        Task.async(fn -> Guardian.refresh_tokens(refresh) end)
      end)
      |> Enum.map(&Task.await(&1, 15_000))

    assert Enum.count(results, &match?({:ok, _, _}, &1)) == 1
    assert Enum.count(results, &match?({:error, _}, &1)) == 7
  end

  test "backup codes are single-use" do
    user = user_fixture()
    {:ok, user, secret, codes, _uri} = Auth.generate_totp_secret(user)
    totp = NimbleTOTP.verification_code(Base.decode32!(secret, padding: false))
    {:ok, user, _access, _refresh} = Auth.enable_totp(user, totp)
    [backup | _] = codes

    assert {:ok, _updated} = Auth.verify_backup_code(user, backup)

    reloaded = Repo.get!(Jutsu.Accounts.User, user.id)
    assert Auth.verify_backup_code(reloaded, backup) == {:error, :invalid_code}
  end

  test "password reset does not lock out a new login", %{conn: conn} do
    password = "Tr0ub4dor&3xmpl"
    user = user_fixture(%{password: password})
    {:ok, _user, old_access, _old_refresh} = Guardian.create_tokens(user)
    {:ok, _user, reset_token} = Auth.generate_password_reset_token(user)
    new_password = "ReviewFix-new-9xKq!"
    Process.sleep(1100)

    assert {:ok, _user} = Auth.reset_password(reset_token, new_password)

    login_conn =
      build_conn()
      |> put_req_header("content-type", "application/json")
      |> post(~p"/api/auth/login", %{email: user.email, password: new_password})

    body = json_response(login_conn, 200)
    assert is_binary(body["access_token"])

    me_conn =
      conn
      |> put_req_header("authorization", "Bearer #{body["access_token"]}")
      |> get(~p"/api/auth/me")

    assert json_response(me_conn, 200)["id"] == user.id

    old_conn =
      build_conn()
      |> put_req_header("authorization", "Bearer #{old_access}")
      |> get(~p"/api/auth/me")

    assert json_response(old_conn, 401)
  end

  test "legacy user revoke marker keeps existing tokens revoked", %{conn: conn} do
    user = user_fixture()
    {:ok, _user, access, _refresh} = Guardian.create_tokens(user)

    assert {:ok, _} = Jutsu.Redis.command(["SETEX", "revoked_user:#{user.id}", 3600, "1"])

    revoked_conn =
      conn
      |> put_req_header("authorization", "Bearer #{access}")
      |> get(~p"/api/auth/me")

    assert json_response(revoked_conn, 401)

    {:ok, _user, new_access, _new_refresh} = Guardian.create_tokens(user)

    fresh_conn =
      build_conn()
      |> put_req_header("authorization", "Bearer #{new_access}")
      |> get(~p"/api/auth/me")

    assert json_response(fresh_conn, 200)["id"] == user.id
  end
end
