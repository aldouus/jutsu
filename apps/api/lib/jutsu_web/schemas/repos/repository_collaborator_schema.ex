defmodule JutsuWeb.Schemas.Repos.RepositoryCollaboratorSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      repository_id: %{type: :string, format: :uuid},
      role_id: %{type: :string, format: :uuid},
      granted_by: %{type: :string, format: :uuid, nullable: true},
      subject_type: %{type: :string},
      subject_id: %{type: :string, format: :uuid},
      granted_at: %{type: :string, format: :"date-time"},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
