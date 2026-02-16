defmodule JutsuWeb.ApiSpec do
  use Oaskit
  alias Oaskit.Spec.{Paths, Server}

  @impl Oaskit
  def spec do
    %{
      openapi: "3.1.0",
      info: %{
        title: "Jutsu API",
        version: "1.0.0",
        description: "Phoenix/Elixir backend for Jutsu"
      },
      servers: [Server.from_config(:jutsu, JutsuWeb.Endpoint)],
      paths: Paths.from_router(JutsuWeb.Router)
    }
  end
end
