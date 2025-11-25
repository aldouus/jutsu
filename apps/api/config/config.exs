# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :jutsu,
  ecto_repos: [Jutsu.Repo],
  generators: [timestamp_type: :utc_datetime, binary_id: true]

# Configures the endpoint
config :jutsu, JutsuWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: JutsuWeb.ErrorJSON],
    layout: false,
    accepts: ~w(json)
  ],
  pubsub_server: Jutsu.PubSub,
  live_view: [signing_salt: "Dfml146o"]

# Jujutsu (jj) integration settings
config :jutsu, :jj,
  repos_root: System.get_env("JJ_REPOS_PATH") || "priv/jj/repos",
  allow_unauthenticated_fetch: true,
  # Git operation timeouts (in milliseconds)
  git_timeout: 120_000,
  port_receive_timeout: 10_000

# Rate limiting with Redis/Valkey backend
config :jutsu, :rate_limit, redis_url: System.get_env("REDIS_URL") || "redis://localhost:6379"

# Configures the mailer
#
# By default it uses the "Local" adapter which stores the emails
# locally. You can see the emails in your browser, at "/dev/mailbox".
#
# For production it's recommended to configure a different adapter
# at the `config/runtime.exs`.
config :jutsu, Jutsu.Mailer, adapter: Swoosh.Adapters.Local

# Configures Elixir's Logger
config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :jutsu, JutsuWeb.Auth.Guardian,
  issuer: System.get_env("JWT_ISSUER") || "jutsu",
  secret_key: System.get_env("JWT_SECRET") || "dev_secret_change_me",
  ttl: {15, :minutes},
  token_ttl: %{
    "access" => {15, :minutes},
    "refresh" => {7, :days}
  }

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
