defmodule JutsuWeb.Schemas.Repos.PullRequests.ReviewCommentSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      body: %{type: :string},
      file_path: %{type: :string},
      line_number: %{type: :integer},
      commit_sha: %{type: :string, description: "Git commit hash (revision) - changes when commit is amended"},
      change_id: %{type: :string, description: "JJ change ID (stable) - persists across amendments"},
      pull_request_id: %{type: :string, format: :uuid},
      review_id: %{type: :string, format: :uuid},
      author_id: %{type: :string, format: :uuid},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"},
      viewer_permissions: %{
        type: :object,
        description: "Permissions for the current viewer (authenticated user) on this review comment",
        properties: %{
          can_edit: %{type: :boolean, description: "Whether the viewer can edit this comment"},
          can_delete: %{type: :boolean, description: "Whether the viewer can delete this comment"}
        }
      }
    }
  })
end
