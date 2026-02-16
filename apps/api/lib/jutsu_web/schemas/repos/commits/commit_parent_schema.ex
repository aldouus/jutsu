defmodule JutsuWeb.Schemas.Repos.Commits.CommitParentSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      commit_id: %{type: :string, format: :uuid},
      parent_commit_id: %{type: :string, format: :uuid},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
