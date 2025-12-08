defmodule JutsuWeb.Schemas.Repos.RepositoryCollaboratorSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      repository_id: %{type: :string, format: :uuid},
      user_id: %{type: :string, format: :uuid},
      role: %{type: :string, enum: ["read", "write", "admin"]},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
