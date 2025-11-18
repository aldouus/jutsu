defmodule Jutsu.Application do
  # See https://hexdocs.pm/elixir/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      JutsuWeb.Telemetry,
      Jutsu.Repo,
      {DNSCluster, query: Application.get_env(:jutsu, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Jutsu.PubSub},
      # Start the Finch HTTP client for sending emails
      {Finch, name: Jutsu.Finch},
      # Start rate limiter with Redis connection
      {Jutsu.RateLimit, [url: Application.get_env(:jutsu, :rate_limit)[:redis_url]]},
      # Start a worker by calling: Jutsu.Worker.start_link(arg)
      # {Jutsu.Worker, arg},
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
end
