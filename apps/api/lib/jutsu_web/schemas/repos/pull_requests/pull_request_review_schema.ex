defmodule JutsuWeb.Schemas.Repos.PullRequests.PullRequestReviewSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      state: %{type: :string},
      pull_request_id: %{type: :string, format: :uuid},
      reviewer_id: %{type: :string, format: :uuid},
      comment_file_id: %{type: :string, format: :uuid},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
