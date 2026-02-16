defmodule JutsuWeb.Schemas.Repos.Repositories.RepositorySchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      name: %{type: :string},
      description: %{type: :string},
      url: %{type: :string},
      visibility: %{type: :string, enum: ["public", "private"]},
      owner_user_id: %{type: :string, format: :uuid},
      owner_team_id: %{type: :string, format: :uuid},
      default_bookmark_id: %{type: :string, format: :uuid},
      stars_count: %{type: :integer},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"},
      viewer_permissions: %{
        type: :object,
        description: "Permissions for the current viewer (authenticated user) on this repository",
        properties: %{
          can_push: %{type: :boolean, description: "Whether the viewer can push to this repository"},
          can_admin: %{type: :boolean, description: "Whether the viewer can administer this repository"},
          can_delete: %{type: :boolean, description: "Whether the viewer can delete this repository"}
        }
      }
    }
  })
end
