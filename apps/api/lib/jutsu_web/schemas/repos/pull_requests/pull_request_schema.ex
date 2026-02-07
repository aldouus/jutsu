defmodule JutsuWeb.Schemas.Repos.PullRequests.PullRequestSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      number: %{type: :integer, description: "Sequential PR number within the repository (#1, #2, etc.)"},
      title: %{type: :string},
      status: %{type: :string},
      merged_at: %{type: :string, format: :"date-time", nullable: true},
      closed_at: %{type: :string, format: :"date-time", nullable: true},
      repository_id: %{type: :string, format: :uuid},
      description_file_id: %{type: :string, format: :uuid, nullable: true},
      source_bookmark_id: %{type: :string, format: :uuid, nullable: true},
      target_bookmark_id: %{type: :string, format: :uuid, nullable: true},
      author_id: %{type: :string, format: :uuid, nullable: true},
      merged_by: %{type: :string, format: :uuid, nullable: true},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"},
      viewer_permissions: %{
        type: :object,
        description: "Permissions for the current viewer (authenticated user) on this pull request",
        properties: %{
          can_merge: %{type: :boolean, description: "Whether the viewer can merge this PR"},
          can_edit: %{type: :boolean, description: "Whether the viewer can edit this PR"},
          can_close: %{type: :boolean, description: "Whether the viewer can close this PR"},
          can_reopen: %{type: :boolean, description: "Whether the viewer can reopen this PR"}
        }
      }
    }
  })
end
