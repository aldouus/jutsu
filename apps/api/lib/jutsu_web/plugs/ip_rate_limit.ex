defmodule JutsuWeb.Plugs.IpRateLimit do
  @moduledoc """
  Global per-IP rate limiting for all API requests.
  Catches vulnerability scanners and brute-force probing
  that spread requests across many different paths.
  """

  import Plug.Conn

  @unauthenticated_limit 30
  @authenticated_limit 300
  @scale :timer.minutes(1)

  def init(opts), do: opts

  def call(conn, _opts) do
    if rate_limiting_disabled?() do
      conn
    else
      {key, limit} = rate_limit_params(conn)

      case Jutsu.RateLimit.hit(key, @scale, limit) do
        {:allow, _count} ->
          conn

        {:deny, retry_after} ->
          retry_after_seconds = div(retry_after, 1000)

          conn
          |> put_resp_header("retry-after", Integer.to_string(retry_after_seconds))
          |> send_resp(429, "Rate limit exceeded. Try again in #{retry_after_seconds} seconds.")
          |> halt()
      end
    end
  end

  def client_ip(conn) do
    remote = format_ip(conn.remote_ip)

    if trusted_proxy?(remote) do
      forwarded_client_ip(conn) || remote
    else
      remote
    end
  end

  defp rate_limit_params(conn) do
    case conn.assigns[:current_user] do
      %{id: user_id} ->
        {"api:global:user:#{user_id}", @authenticated_limit}

      _ ->
        ip = client_ip(conn)
        {"api:global:ip:#{ip}", @unauthenticated_limit}
    end
  end

  defp format_ip(ip) when is_tuple(ip) do
    ip |> :inet.ntoa() |> to_string()
  end

  defp format_ip(ip) when is_binary(ip), do: ip
  defp format_ip(_), do: "unknown"

  defp forwarded_client_ip(conn) do
    case get_req_header(conn, "x-forwarded-for") do
      [header | _] ->
        header
        |> String.split(",")
        |> List.first()
        |> String.trim()
        |> case do
          "" -> nil
          ip -> ip
        end

      _ ->
        nil
    end
  end

  defp trusted_proxy?(ip) do
    proxies =
      Application.get_env(:jutsu, :rate_limit, [])
      |> Keyword.get(:trusted_proxies, [])

    ip in List.wrap(proxies)
  end

  defp rate_limiting_disabled? do
    Application.get_env(:jutsu, :rate_limit, []) |> Keyword.get(:disabled, false)
  end
end
