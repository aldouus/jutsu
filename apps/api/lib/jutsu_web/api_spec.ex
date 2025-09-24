defmodule JutsuWeb.ApiSpec do
  @behaviour OpenApiSpex.OpenApi
  alias OpenApiSpex.{OpenApi, Info, Paths, Server}
  alias JutsuWeb.{Endpoint, Router}

  @impl OpenApiSpex.OpenApi
  def spec do
    %OpenApi{
      servers: [Server.from_endpoint(Endpoint)],
      info: %Info{title: "Jutsu API", version: "1.0.0"},
      paths: Paths.from_router(Router)
    }
    |> OpenApiSpex.resolve_schema_modules()
  end
end

