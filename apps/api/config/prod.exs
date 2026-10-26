import Config

# Configures Swoosh API Client
config :swoosh, api_client: Swoosh.ApiClient.Finch, finch_name: Jutsu.Finch

# Disable Swoosh Local Memory Storage
config :swoosh, local: false

config :sentry,
  dsn:
    "https://b1b44c69910d4ee5bedcee3d742714a7@o4508946897043456.ingest.de.sentry.io/4510924226232400",
  environment_name: Mix.env(),
  enable_source_code_context: true,
  root_source_code_paths: [File.cwd!()]

# Do not print debug messages in production
config :logger, level: :info

# Runtime production configuration, including reading
# of environment variables, is done on config/runtime.exs.
