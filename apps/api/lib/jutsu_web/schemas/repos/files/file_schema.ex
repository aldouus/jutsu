defmodule JutsuWeb.Schemas.Repos.Files.FileSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      path: %{type: :string},
      repository_id: %{type: :string, format: :uuid},
      blob_id: %{type: :string, format: :uuid},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
