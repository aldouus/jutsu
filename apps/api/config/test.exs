import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :jutsu, Jutsu.Repo,
  url: System.get_env("DATABASE_URL"),
  username: System.get_env("DB_USERNAME") || "postgres",
  password: System.get_env("DB_PASSWORD") || "postgres",
  hostname: System.get_env("DB_HOSTNAME") || "localhost",
  database: System.get_env("DB_NAME") || "jutsu_test#{System.get_env("MIX_TEST_PARTITION")}",
  ssl: false,
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: String.to_integer(System.get_env("POOL_SIZE") || "#{System.schedulers_online() * 2}")

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :jutsu, JutsuWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "6ZqVrJGJnbavpyvcip/IYtUTLZInbRlzkhvBjFvGsa/95IGIHJgSs4hhMWzwZKsA",
  server: false

# In test we don't send emails
config :jutsu, Jutsu.Mailer, adapter: Swoosh.Adapters.Test

# Disable swoosh api client as it is only required for production adapters
config :swoosh, :api_client, false

# Print only warnings and errors during test
config :logger, level: :warning

# Disable SSH daemon during tests
config :jutsu, :ssh, enabled: false

config :jutsu, :rate_limit, disabled: true

# Oban testing mode
config :jutsu, Oban, testing: :manual

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime
