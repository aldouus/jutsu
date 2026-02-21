import Config

# Configures Swoosh API Client
config :swoosh, api_client: Swoosh.ApiClient.Finch, finch_name: Jutsu.Finch

# Disable Swoosh Local Memory Storage
config :swoosh, local: false

config :sentry,
  dsn: "https://789ee0c98ca3d306c67219667b7ff57f@o4508946897043456.ingest.de.sentry.io/4510924065931344",
  environment_name: Mix.env(),
  enable_source_code_context: true,
  root_source_code_paths: [File.cwd!()]

# Do not print debug messages in production
config :logger, level: :info

# Runtime production configuration, including reading
# of environment variables, is done on config/runtime.exs.
