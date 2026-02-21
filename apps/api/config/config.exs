# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :jutsu,
  env: config_env(),
  ecto_repos: [Jutsu.Repo],
  generators: [timestamp_type: :utc_datetime, binary_id: true]

# Configures the endpoint
config :jutsu, JutsuWeb.Endpoint,
  url: [host: "localhost", port: 4000],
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
  git_idle_timeout: 1_800_000,
  # Maximum repository size on disk (bytes). Default: 10 GB
  max_repo_size: 10_737_418_240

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

# Avatar upload settings
config :jutsu, :avatars,
  enabled: true,
  max_file_size: 2_097_152,
  allowed_mime_types: ~w(image/jpeg image/png image/webp image/avif image/gif),
  sizes: [64, 512, 1024],
  bucket_name: System.get_env("R2_BUCKET_NAME") || "jutsu-uploads",
  public_url_base: System.get_env("R2_PUBLIC_URL"),
  upload_timeout: 30_000

config :ex_aws,
  access_key_id: System.get_env("R2_ACCESS_KEY_ID"),
  secret_access_key: System.get_env("R2_SECRET_ACCESS_KEY"),
  region: "auto",
  json_codec: Jason

config :ex_aws, :s3,
  scheme: "https://",
  host: System.get_env("R2_ENDPOINT") || "your-account-id.r2.cloudflarestorage.com",
  region: "auto"

# SSH daemon configuration
config :jutsu, :ssh,
  enabled: true,
  port: 2222,
  host_key_dir: "priv/ssh/host_keys",
  max_sessions: 100_000

# WebAuthn/Passkey configuration
config :jutsu, :webauthn,
  rp_id: "localhost",
  rp_origin: "http://localhost:3000"

config :wax_,
  origin: "http://localhost:3000",
  rp_id: "localhost"

# Oban background job processing
config :jutsu, Oban,
  engine: Oban.Engines.Basic,
  repo: Jutsu.Repo,
  queues: [imports: 2, sync: 2, deletions: 1, actions: 5],
  plugins: [
    {Oban.Plugins.Cron,
     crontab: [
       {"*/5 * * * *", Jutsu.Actions.Workers.RunnerHealthWorker},
       {"*/10 * * * *", Jutsu.Actions.Workers.RunTimeoutWorker},
       {"0 3 * * *", Jutsu.Actions.Workers.LogArchivalWorker}
     ]}
  ]

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
