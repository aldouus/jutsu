defmodule JutsuWeb.Schemas.Repos.PullRequests.PullRequestAssigneeSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      user_id: %{type: :string, format: :uuid},
      pull_request_id: %{type: :string, format: :uuid},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
