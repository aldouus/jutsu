defmodule Jutsu.RateLimit do
  @moduledoc """
  Rate limiting using Hammer with Redis/Valkey backend.

  ## Configuration

  Set Redis/Valkey connection via environment variable:

      REDIS_URL=redis://localhost:6379  # default

  Or configure in config files:

      config :jutsu, :rate_limit,
        redis_url: "redis://localhost:6379"
  """

  use Hammer,
    backend: Hammer.Redis,
    prefix: "jutsu:rate_limit:",
    timeout: :infinity
end
