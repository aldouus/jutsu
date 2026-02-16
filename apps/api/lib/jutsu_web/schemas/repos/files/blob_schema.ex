defmodule JutsuWeb.Schemas.Repos.Files.BlobSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      size: %{type: :number},
      sha: %{type: :string},
      r2_key: %{type: :string},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
