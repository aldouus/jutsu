defmodule JutsuWeb.HealthController do
  use JutsuWeb, :controller

  tags ["health"]

  operation :index,
    operation_id: "health",
    summary: "Health Check",
    responses: [
      ok: [
        description: "Jutsu API is LIVE",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                message: %{type: :string}
              }
            }
          ]
        }
      ]
    ]

  def index(conn, _params) do
    json(conn, %{message: "Jutsu API is LIVE - #{Application.get_env(:jutsu, :env) || "prod"}"})
  end

  operation :ping,
    operation_id: "ping",
    summary: "Ping",
    responses: [
      ok: [
        description: "Pong",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                message: %{type: :string}
              }
            }
          ]
        }
      ]
    ]

  def ping(conn, _params) do
    json(conn, %{message: "pong"})
  end
end
