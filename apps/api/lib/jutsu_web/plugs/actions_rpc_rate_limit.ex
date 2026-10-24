defmodule JutsuWeb.Plugs.ActionsRpcRateLimit do
  import Plug.Conn

  @anonymous_limit 30
  @runner_limit 600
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
          |> put_resp_content_type("application/json")
          |> send_resp(
            429,
            Jason.encode!(%{
              "code" => 429,
              "message" => "Rate limit exceeded. Try again in #{retry_after_seconds} seconds."
            })
          )
          |> halt()
      end
    end
  end

  defp rate_limit_params(conn) do
    case Jutsu.Actions.ConnectRPC.Auth.authenticate_runner(conn) do
      {:ok, runner} ->
        {"actions:rpc:runner:#{runner.id}", @runner_limit}

      _ ->
        ip = JutsuWeb.Plugs.IpRateLimit.client_ip(conn)
        {"actions:rpc:ip:#{ip}", @anonymous_limit}
    end
  end

  defp rate_limiting_disabled? do
    Application.get_env(:jutsu, :rate_limit, []) |> Keyword.get(:disabled, false)
  end
end
