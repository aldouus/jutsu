defmodule JutsuWeb.Schemas.Repos.Commits.CommitFileSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      commit_id: %{type: :string, format: :uuid},
      file_id: %{type: :string, format: :uuid},
      blob_id: %{type: :string, format: :uuid},
      old_blob_id: %{type: :string, format: :uuid},
      change_type: %{type: :string, enum: ["added", "modified", "deleted", "renamed"]},
      lines_added: %{type: :integer},
      lines_deleted: %{type: :integer},
      path: %{type: :string},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
