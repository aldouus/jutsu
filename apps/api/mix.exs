defmodule Jutsu.MixProject do
  use Mix.Project

  def project do
    [
      app: :jutsu,
      version: "0.1.0",
      elixir: "~> 1.14",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      aliases: aliases(),
      deps: deps(),
      compilers: [:phoenix_live_view] ++ Mix.compilers(),
      listeners: [Phoenix.CodeReloader]
    ]
  end

  # Configuration for the OTP application.
  #
  # Type `mix help compile.app` for more information.
  def application do
    [
      mod: {Jutsu.Application, []},
      extra_applications: [:logger, :runtime_tools, :ssl, :ssh, :public_key, :crypto]
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Specifies your project dependencies.
  #
  # Type `mix help deps` for examples and options.
  defp deps do
    [
      {:lazy_html, ">= 0.0.0", only: :test},
      {:phoenix, "~> 1.8.1"},
      {:phoenix_ecto, "~> 4.5"},
      {:ecto_sql, "~> 3.10"},
      {:postgrex, ">= 0.0.0"},
      {:phoenix_live_dashboard, "~> 0.8.3"},
      {:swoosh, "~> 1.5"},
      {:gen_smtp, "~> 1.0"},
      {:finch, "~> 0.20.0"},
      {:telemetry_metrics, "~> 1.0"},
      {:telemetry_poller, "~> 1.0"},
      {:gettext, "~> 0.26"},
      {:jason, "~> 1.2"},
      {:dns_cluster, "~> 0.1.1"},
      {:bandit, "~> 1.5"},
      {:guardian, "~> 2.3"},
      {:bodyguard, "~> 2.4"},
      {:argon2_elixir, "~> 4.1"},
      {:cors_plug, "~> 3.0"},
      {:dotenvy, "~> 1.1"},
      {:git_cli, "~> 0.3.0"},
      {:oaskit, "~> 0.8"},
      {:hammer, "~> 7.1"},
      {:hammer_backend_redis, "~> 7.1"},
      {:nimble_totp, "~> 1.0"},
      {:ex_aws, "~> 2.6"},
      {:ex_aws_s3, "~> 2.5"},
      {:sentry, "~> 10.2"},
      {:hackney, "~> 1.20"},
      {:sweet_xml, "~> 0.7.5"},
      {:image, "~> 0.62.1"},
      {:wax_, "~> 0.7"},
      {:zxcvbn, "~> 0.3.0"},
      {:oban, "~> 2.20"},
      {:protobuf, "~> 0.13"},
      {:yaml_elixir, "~> 2.11"}
    ]
  end

  # Aliases are shortcuts or tasks specific to the current project.
  # For example, to install project dependencies and perform other setup tasks, run:
  #
  #     $ mix setup
  #
  # See the documentation for `Mix` for more info on aliases.
  defp aliases do
    [
      setup: ["deps.get", "ecto.setup"],
      "ecto.setup": ["ecto.create", "ecto.migrate", "run priv/repo/seeds.exs"],
      "ecto.reset": ["ecto.drop", "ecto.setup"],
      test: ["ecto.create --quiet", "ecto.migrate --quiet", "run priv/repo/seeds.exs", "test"],
      oas: ["openapi.dump JutsuWeb.ApiSpec -o priv/static/openapi.json"]
    ]
  end
end
