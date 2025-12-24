defmodule JutsuWeb.Schemas.Repos.PullRequests.PullRequestSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      title: %{type: :string},
      status: %{type: :string},
      merged_at: %{type: :string, format: :"date-time"},
      closed_at: %{type: :string, format: :"date-time"},
      repository_id: %{type: :string, format: :uuid},
      description_file_id: %{type: :string, format: :uuid},
      source_branch_id: %{type: :string, format: :uuid},
      target_branch_id: %{type: :string, format: :uuid},
      author_id: %{type: :string, format: :uuid},
      merged_by: %{type: :string, format: :uuid},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
