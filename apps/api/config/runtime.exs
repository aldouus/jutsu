import Config
import Dotenvy

# config/runtime.exs is executed for all environments, including
# during releases. It is executed after compilation and before the
# system starts, so it is typically used to load production configuration
# and secrets from environment variables or elsewhere. Do not define
# any compile-time configuration in here, as it won't be applied.
# The block below contains prod specific runtime configuration.

env_dir_prefix = System.get_env("RELEASE_ROOT") || Path.expand("..", __DIR__)

source!([
  Path.absname(".env", env_dir_prefix),
  Path.absname(".#{config_env()}.env", env_dir_prefix),
  Path.absname(".#{config_env()}.overrides.env", env_dir_prefix),
  System.get_env()
])

jwt_secret =
  JutsuWeb.Auth.RuntimeSecrets.jwt_secret!(
    config_env(),
    env!("JWT_SECRET", :string, nil)
  )

config :jutsu, JutsuWeb.Auth.Guardian,
  issuer: env!("JWT_ISSUER", :string, "jutsu"),
  secret_key: jwt_secret

if config_env() == :prod do
  case System.get_env("SENTRY_DSN") do
    dsn when is_binary(dsn) and dsn != "" ->
      config :sentry, dsn: dsn

    _ ->
      :ok
  end
end

# ## Using releases
#
# If you use `mix release`, you need to explicitly enable the server
# by passing the PHX_SERVER=true when you start it:
#
#     PHX_SERVER=true bin/jutsu start
#
# Alternatively, you can use `mix phx.gen.release` to generate a `bin/server`
# script that automatically sets the env var above.
if System.get_env("PHX_SERVER") do
  config :jutsu, JutsuWeb.Endpoint, server: true
end

# Actions secret key for encrypting workflow secrets (AES-256-GCM)
if config_env() == :prod do
  actions_secret_key =
    System.get_env("ACTIONS_SECRET_KEY") ||
      raise "ACTIONS_SECRET_KEY environment variable is required in production"

  config :jutsu, :actions, secret_key: Base.decode64!(actions_secret_key)
else
  if actions_secret_key = System.get_env("ACTIONS_SECRET_KEY") do
    config :jutsu, :actions, secret_key: Base.decode64!(actions_secret_key)
  else
    config :jutsu, :actions, secret_key: :crypto.strong_rand_bytes(32)
  end
end

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      environment variable DATABASE_URL is missing.
      For example: ecto://USER:PASS@HOST/DATABASE
      """

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  config :jutsu, Jutsu.Repo,
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "10"),
    socket_options: maybe_ipv6

  # Cloudflare R2 configuration for avatar uploads
  config :jutsu, :avatars,
    bucket_name: env!("R2_BUCKET_NAME", :string),
    public_url_base: env!("R2_PUBLIC_URL", :string)

  config :ex_aws,
    access_key_id: env!("R2_ACCESS_KEY_ID", :string),
    secret_access_key: env!("R2_SECRET_ACCESS_KEY", :string)

  r2_endpoint_raw = env!("R2_ENDPOINT", :string)

  {r2_scheme, r2_host} =
    case Regex.run(~r{^(https?://)(.+)}, r2_endpoint_raw) do
      [_, scheme, host] -> {scheme, host}
      _ -> {"https://", r2_endpoint_raw}
    end

  config :ex_aws, :s3,
    scheme: r2_scheme,
    host: r2_host,
    region: "auto"

  # The secret key base is used to sign/encrypt cookies and other secrets.
  # A default value is used in config/dev.exs and config/test.exs but you
  # want to use a different value for prod and you most likely don't want
  # to check this value into version control, so we use an environment
  # variable instead.
  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  host = System.get_env("PHX_HOST") || "example.com"
  port = String.to_integer(System.get_env("PORT") || "4000")

  config :jutsu, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  config :jutsu, JutsuWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [
      # Enable IPv6 and bind on all interfaces.
      # Set it to  {0, 0, 0, 0, 0, 0, 0, 1} for local network only access.
      # See the documentation on https://hexdocs.pm/bandit/Bandit.html#t:options/0
      # for details about using IPv6 vs IPv4 and loopback vs public addresses.
      ip: {0, 0, 0, 0, 0, 0, 0, 0},
      port: port
    ],
    secret_key_base: secret_key_base

  # ## SSL Support
  #
  # To get SSL working, you will need to add the `https` key
  # to your endpoint configuration:
  #
  #     config :jutsu, JutsuWeb.Endpoint,
  #       https: [
  #         ...,
  #         port: 443,
  #         cipher_suite: :strong,
  #         keyfile: System.get_env("SOME_APP_SSL_KEY_PATH"),
  #         certfile: System.get_env("SOME_APP_SSL_CERT_PATH")
  #       ]
  #
  # The `cipher_suite` is set to `:strong` to support only the
  # latest and more secure SSL ciphers. This means old browsers
  # and clients may not be supported. You can set it to
  # `:compatible` for wider support.
  #
  # `:keyfile` and `:certfile` expect an absolute path to the key
  # and cert in disk or a relative path inside priv, for example
  # "priv/ssl/server.key". For all supported SSL configuration
  # options, see https://hexdocs.pm/plug/Plug.SSL.html#configure/1
  #
  # We also recommend setting `force_ssl` in your config/prod.exs,
  # ensuring no data is ever sent via http, always redirecting to https:
  #
  #     config :jutsu, JutsuWeb.Endpoint,
  #       force_ssl: [hsts: true]
  #
  # Check `Plug.SSL` for all available options in `force_ssl`.

  # Git repository storage path
  if jj_repos_path = System.get_env("JJ_REPOS_PATH") do
    config :jutsu, :jj, repos_root: jj_repos_path
  end

  # SSH daemon configuration
  if System.get_env("SSH_ENABLED") do
    config :jutsu, :ssh,
      enabled: System.get_env("SSH_ENABLED") != "false",
      port: String.to_integer(System.get_env("SSH_PORT") || "2222"),
      host_key_dir: System.get_env("SSH_HOST_KEY_DIR") || "priv/ssh/host_keys",
      max_sessions: String.to_integer(System.get_env("SSH_MAX_SESSIONS") || "100000")
  end

  {webauthn_rp_id, webauthn_rp_origin} =
    JutsuWeb.Auth.RuntimeSecrets.webauthn_rp!(
      :prod,
      env!("WEBAUTHN_RP_ID", :string, nil),
      env!("WEBAUTHN_RP_ORIGIN", :string, nil)
    )

  config :jutsu, :webauthn,
    rp_id: webauthn_rp_id,
    rp_origin: webauthn_rp_origin

  config :wax_,
    origin: webauthn_rp_origin,
    rp_id: webauthn_rp_id

  if System.get_env("SMTP_HOST") do
    config :jutsu, Jutsu.Mailer,
      adapter: Swoosh.Adapters.SMTP,
      relay: env!("SMTP_HOST", :string),
      port: String.to_integer(System.get_env("SMTP_PORT") || "587"),
      username: env!("SMTP_USERNAME", :string),
      password: env!("SMTP_PASSWORD", :string),
      ssl: System.get_env("SMTP_SSL") == "true",
      tls: :if_available,
      auth: :always
  end
end

if config_env() == :dev do
  if System.get_env("SMTP_HOST") do
    config :jutsu, Jutsu.Mailer,
      adapter: Swoosh.Adapters.SMTP,
      relay: System.get_env("SMTP_HOST"),
      port: String.to_integer(System.get_env("SMTP_PORT") || "587"),
      username: System.get_env("SMTP_USERNAME"),
      password: System.get_env("SMTP_PASSWORD"),
      ssl: System.get_env("SMTP_SSL") == "true",
      tls: :if_available,
      auth: :always
  end

  # R2/MinIO configuration for development
  if System.get_env("R2_ACCESS_KEY_ID") && System.get_env("R2_SECRET_ACCESS_KEY") do
    config :ex_aws,
      access_key_id: System.get_env("R2_ACCESS_KEY_ID"),
      secret_access_key: System.get_env("R2_SECRET_ACCESS_KEY")

    config :ex_aws, :s3,
      scheme: "http://",
      host: System.get_env("R2_ENDPOINT") || "localhost:9000",
      region: "auto"

    config :jutsu, :avatars,
      bucket_name: System.get_env("R2_BUCKET_NAME") || "jutsu-uploads",
      public_url_base: System.get_env("R2_PUBLIC_URL") || "http://localhost:9000/jutsu-uploads"
  end
end

# Configure Redis/Valkey for rate limiting (all environments)
trusted_proxies =
  (System.get_env("TRUSTED_PROXIES") || "")
  |> String.split(",", trim: true)
  |> Enum.map(&String.trim/1)
  |> Enum.reject(&(&1 == ""))

config :jutsu, :rate_limit,
  redis_url: System.get_env("REDIS_URL") || "redis://localhost:6379",
  trusted_proxies: trusted_proxies

if System.get_env("JUTSU_ENABLE_RATE_LIMIT") in ~w(1 true) do
  config :jutsu, :rate_limit, disabled: false
end

config :jutsu, :actions, clone_base_url: System.get_env("ACTIONS_CLONE_BASE_URL")
