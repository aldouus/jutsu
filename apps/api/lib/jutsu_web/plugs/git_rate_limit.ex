defmodule JutsuWeb.Plugs.GitRateLimit do
  @moduledoc """
  Rate limiting plug for Git HTTP endpoints to prevent abuse and DoS attacks.

  This plug implements different rate limits for authenticated vs unauthenticated
  requests, and separate limits for fetch vs push operations.
  """

  import Plug.Conn

  @unauthenticated_limit 60
  @authenticated_fetch_limit 300
  @push_limit 100
  @scale :timer.minutes(1)

  def init(opts), do: opts

  def call(conn, _opts) do
    if rate_limiting_disabled?() do
      conn
    else
      service = get_service(conn)
      user = conn.assigns[:current_user]

      {key, limit} = get_rate_limit_params(service, user, conn)

      case Jutsu.RateLimit.hit(key, @scale, limit) do
        {:allow, _count} ->
          conn

        {:deny, retry_after} ->
          retry_after_seconds = div(retry_after, 1000)

          conn
          |> put_resp_header("retry-after", Integer.to_string(retry_after_seconds))
          |> put_resp_header("x-ratelimit-limit", Integer.to_string(limit))
          |> put_resp_header("x-ratelimit-reset", Integer.to_string(retry_after_seconds))
          |> send_resp(429, "Rate limit exceeded. Try again in #{retry_after_seconds} seconds.")
          |> halt()
      end
    end
  end

  defp get_service(conn) do
    cond do
      conn.path_info |> List.last() == "git-receive-pack" ->
        :push

      conn.path_info |> List.last() == "git-upload-pack" ->
        :fetch

      true ->
        # For info/refs endpoint, check service query param
        case conn.params["service"] do
          "git-receive-pack" -> :push
          "git-upload-pack" -> :fetch
          _ -> :fetch
        end
    end
  end

  defp get_rate_limit_params(service, user, conn) do
    case {service, user} do
      {:push, %{id: user_id}} ->
        {"git:push:user:#{user_id}", @push_limit}

      {:fetch, %{id: user_id}} ->
        {"git:fetch:user:#{user_id}", @authenticated_fetch_limit}

      {:fetch, nil} ->
        ip = get_remote_ip(conn)
        {"git:fetch:ip:#{ip}", @unauthenticated_limit}

      # Shouldn't happen (push without auth)      
      {:push, nil} ->
        ip = get_remote_ip(conn)
        {"git:push:ip:#{ip}", @push_limit}
    end
  end

  defp get_remote_ip(conn) do
    case get_req_header(conn, "x-forwarded-for") do
      [ip | _] ->
        # Take first IP from X-Forwarded-For chain
        ip
        |> String.split(",")
        |> List.first()
        |> String.trim()

      [] ->
        # Fall back to remote_ip from conn
        conn.remote_ip
        |> :inet.ntoa()
        |> to_string()
    end
  end

  defp rate_limiting_disabled? do
    Application.get_env(:jutsu, :rate_limit, []) |> Keyword.get(:disabled, false)
  end
end
