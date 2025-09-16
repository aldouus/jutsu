defmodule JutsuWeb.HealthController do
  use JutsuWeb, :controller

  def index(conn, _params) do
    text(conn, "Jutsu API is LIVE - #{Mix.env()}")
  end

  def ping(conn, _params) do
    json(conn, %{message: "pong"})
  end
end
