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

  defp maybe_auth_bearer(%{halted: true} = conn), do: conn

  defp maybe_auth_bearer(conn) do
    case get_req_header(conn, "authorization") do
      ["Bearer " <> token | _] ->
        with {:ok, claims} <- Guardian.decode_and_verify(token, %{"typ" => "access"}),
             {:ok, user} <- Guardian.resource_from_claims(claims) do
          assign(conn, :current_user, user)
        else
          _ -> reject(conn, "Bearer")
        end

      _ ->
        conn
    end
  end

  defp maybe_auth_basic(%{halted: true} = conn), do: conn

  defp maybe_auth_basic(conn) do
    case get_req_header(conn, "authorization") do
      ["Basic " <> b64 | _] ->
        with {:ok, decoded} <- Base.decode64(b64),
             [username_or_email, password] <- String.split(decoded, ":", parts: 2),
             %{} = user <- get_user_by_username_or_email(username_or_email),
             true <- Argon2.verify_pass(password, user.hashed_password) do
          if user.totp_enabled do
            reject(conn, "Basic realm=\"jutsu\"")
          else
            assign(conn, :current_user, user)
          end
        else
          false ->
            conn

          nil ->
            Argon2.no_user_verify()
            conn

          _ ->
            conn
        end

      _ ->
        conn
    end
  end

  defp reject(conn, challenge) do
    conn
    |> put_resp_header("www-authenticate", challenge)
    |> send_resp(401, "Unauthorized")
    |> halt()
  end

  defp get_user_by_username_or_email(username_or_email) do
    Accounts.get_user_by_username(username_or_email) ||
      Accounts.get_user_by_email(username_or_email)
  end
end
