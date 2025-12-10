defmodule JutsuWeb.Schemas.Repos.Collaborators.RepositoryCollaboratorSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      subject_type: %{type: :string},
      subject_id: %{type: :string, format: :uuid},
      granted_at: %{type: :string, format: :"date-time"},
      repository_id: %{type: :string, format: :uuid},
      role_id: %{type: :string, format: :uuid},
      granted_by: %{type: :string, format: :uuid, nullable: true},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
