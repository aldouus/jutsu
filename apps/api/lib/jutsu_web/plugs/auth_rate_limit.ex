defmodule JutsuWeb.Plugs.AuthRateLimit do
  @moduledoc """
  Rate limiting for authentication endpoints using Hammer and Redis.
  """
  import Plug.Conn
  import Phoenix.Controller, only: [json: 2]

  def init(opts), do: opts

  def call(conn, opts) do
    if rate_limiting_disabled?() do
      conn
    else
      action = Keyword.get(opts, :action, :default)
      rate_limit(conn, action)
    end
  end

  defp rate_limit(conn, :login) do
    ip = get_ip(conn)
    check_rate_limit(conn, "auth:login:#{ip}", 5, 900_000, "Too many login attempts")
  end

  defp rate_limit(conn, :register) do
    ip = get_ip(conn)
    check_rate_limit(conn, "auth:register:#{ip}", 3, 3_600_000, "Too many registration attempts")
  end

  defp rate_limit(conn, :password_reset_request) do
    # Use email from params if available, otherwise IP
    identifier = get_identifier_from_params(conn, "email") || get_ip(conn)

    check_rate_limit(
      conn,
      "auth:reset:#{identifier}",
      3,
      3_600_000,
      "Too many password reset requests"
    )
  end

  defp rate_limit(conn, :email_verification_resend) do
    identifier = get_identifier_from_params(conn, "email") || get_ip(conn)

    check_rate_limit(
      conn,
      "auth:verify:#{identifier}",
      3,
      3_600_000,
      "Too many verification requests"
    )
  end

  defp rate_limit(conn, :two_factor_verify) do
    # Use user_id from token if authenticated, otherwise IP
    user_id = get_current_user_id(conn) || get_ip(conn)
    check_rate_limit(conn, "auth:2fa:#{user_id}", 5, 300_000, "Too many 2FA attempts")
  end

  defp rate_limit(conn, :refresh) do
    ip = get_ip(conn)
    check_rate_limit(conn, "auth:refresh:#{ip}", 20, 60_000, "Too many refresh attempts")
  end

  defp rate_limit(conn, :password_reset) do
    ip = get_ip(conn)
    check_rate_limit(conn, "auth:reset_exec:#{ip}", 5, 900_000, "Too many password reset attempts")
  end

  defp rate_limit(conn, :openapi_access) do
    ip = get_ip(conn)
    check_rate_limit(conn, "api:openapi:#{ip}", 10, 60_000, "Too many requests")
  end

  defp rate_limit(conn, :api_list) do
    user_id = get_current_user_id(conn)
    ip = get_ip(conn)
    key = if user_id, do: "api:list:user:#{user_id}", else: "api:list:ip:#{ip}"
    limit = if user_id, do: 512, else: 128
    check_rate_limit(conn, key, limit, 60_000, "Too many requests")
  end

  defp rate_limit(conn, _), do: conn

  defp check_rate_limit(conn, key, limit, scale_ms, error_message) do
    case Jutsu.RateLimit.hit(key, scale_ms, limit) do
      {:allow, _count} ->
        conn

      {:deny, retry_after} ->
        conn
        |> put_status(:too_many_requests)
        |> put_resp_header("retry-after", to_string(div(retry_after, 1000)))
        |> json(%{error: error_message, retry_after: div(retry_after, 1000)})
        |> halt()
    end
  end

  defp get_ip(conn) do
    case get_req_header(conn, "x-forwarded-for") do
      [ip | _] -> ip
      [] -> to_string(:inet_parse.ntoa(conn.remote_ip))
    end
  end

  defp get_identifier_from_params(conn, key) do
    case conn.body_params do
      %{^key => value} when is_binary(value) -> value
      _ -> nil
    end
  end

  defp get_current_user_id(conn) do
    case conn.assigns[:current_user] do
      %{id: id} -> id
      _ -> nil
    end
  end

  defp rate_limiting_disabled? do
    Application.get_env(:jutsu, :rate_limit, []) |> Keyword.get(:disabled, false)
  end
end
