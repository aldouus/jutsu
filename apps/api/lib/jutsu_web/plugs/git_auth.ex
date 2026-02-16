defmodule JutsuWeb.Plugs.GitAuth do
  @moduledoc false

  import Plug.Conn

  alias Jutsu.Accounts
  alias JutsuWeb.Auth.Guardian

  def init(opts), do: opts

  def call(conn, _opts) do
    conn
    |> maybe_auth_bearer()
    |> maybe_auth_basic()
  end

  defp maybe_auth_bearer(conn) do
    case get_req_header(conn, "authorization") do
      ["Bearer " <> token | _] ->
        with {:ok, claims} <- Guardian.decode_and_verify(token),
             {:ok, user} <- Guardian.resource_from_claims(claims) do
          assign(conn, :current_user, user)
        else
          _ -> conn
        end

      _ ->
        conn
    end
  end

  defp maybe_auth_basic(conn) do
    case get_req_header(conn, "authorization") do
      ["Basic " <> b64 | _] ->
        with {:ok, decoded} <- Base.decode64(b64),
             [username_or_email, password] <- String.split(decoded, ":", parts: 2),
             %{} = user <- get_user_by_username_or_email(username_or_email),
             true <- Argon2.verify_pass(password, user.hashed_password) do
          assign(conn, :current_user, user)
        else
          {:error, reason} ->
            require Logger
            Logger.debug("Basic auth failed: #{inspect(reason)}")
            conn

          false ->
            require Logger
            Logger.debug("Basic auth failed: password verification failed")
            conn

          nil ->
            Argon2.no_user_verify()
            require Logger
            Logger.debug("Basic auth failed: user not found")
            conn

          _ ->
            require Logger
            Logger.debug("Basic auth failed: unknown reason")
            conn
        end

      _ ->
        conn
    end
  end

  defp get_user_by_username_or_email(username_or_email) do
    # Try username first, then email
    Accounts.get_user_by_username(username_or_email) ||
      Accounts.get_user_by_email(username_or_email)
  end
end

