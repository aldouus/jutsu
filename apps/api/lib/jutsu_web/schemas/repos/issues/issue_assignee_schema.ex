defmodule JutsuWeb.Schemas.Repos.Issues.IssueAssigneeSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      user_id: %{type: :string, format: :uuid},
      issue_id: %{type: :string, format: :uuid},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
