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
      default_branch_id: %{type: :string, format: :uuid},
      stars_count: %{type: :integer},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
