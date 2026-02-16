defmodule Jutsu.Repo do
  use Ecto.Repo,
    otp_app: :jutsu,
    adapter: Ecto.Adapters.Postgres
end
