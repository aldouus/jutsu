defmodule Jutsu.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    :logger.add_handler(:sentry_handler, Sentry.LoggerHandler, %{
      config: %{metadata: [:file, :line]}
    })

    Jutsu.Release.migrate()

    children = [
      JutsuWeb.Telemetry,
      Jutsu.Repo,
      {DNSCluster, query: Application.get_env(:jutsu, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Jutsu.PubSub},
      # Start the Finch HTTP client for sending emails
      {Finch, name: Jutsu.Finch},
      # Start shared Redis connection
      Jutsu.Redis,
      # Start rate limiter with Redis connection
      {Jutsu.RateLimit, redis_opts()},
      # Start SSH daemon (returns :ignore when disabled)
      Jutsu.SSH.Daemon,
      # Start Oban for background jobs
      {Oban, Application.fetch_env!(:jutsu, Oban)},
      # Start to serve requests, typically the last entry
      JutsuWeb.Endpoint
    ]

    # See https://hexdocs.pm/elixir/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Jutsu.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    JutsuWeb.Endpoint.config_change(changed, removed)
    :ok
  end

  defp redis_opts do
    redis_url = Application.get_env(:jutsu, :rate_limit)[:redis_url] || "redis://localhost:6379"
    uri = URI.parse(redis_url)

    [
      host: uri.host,
      port: uri.port || 6379,
      password: extract_password(uri),
      socket_opts: [:inet]
    ]
  end

  defp extract_password(%URI{userinfo: nil}), do: nil

  defp extract_password(%URI{userinfo: userinfo}) do
    case String.split(userinfo, ":", parts: 2) do
      [_, password] -> password
      _ -> nil
    end
  end
end
