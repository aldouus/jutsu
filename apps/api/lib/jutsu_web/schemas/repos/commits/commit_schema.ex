defmodule JutsuWeb.Schemas.Repos.Commits.CommitSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      message: %{type: :string},
      sha: %{type: :string},
      change_id: %{type: :string},
      committed_at: %{type: :string, format: :"date-time"},
      repository_id: %{type: :string, format: :uuid},
      author_id: %{type: :string, format: :uuid},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
