defmodule JutsuWeb.Schemas.Repos.Issues.IssueSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      title: %{type: :string},
      status: %{type: :string},
      closed_at: %{type: :string, format: :"date-time"},
      repository_id: %{type: :string, format: :uuid},
      description_file_id: %{type: :string, format: :uuid},
      author_id: %{type: :string, format: :uuid},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
