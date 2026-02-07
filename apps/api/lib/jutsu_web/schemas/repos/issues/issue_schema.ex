defmodule JutsuWeb.Schemas.Repos.Issues.IssueSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      title: %{type: :string},
      status: %{type: :string},
      closed_at: %{type: :string, format: :"date-time", nullable: true},
      repository_id: %{type: :string, format: :uuid},
      description_file_id: %{type: :string, format: :uuid, nullable: true},
      author_id: %{type: :string, format: :uuid, nullable: true},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"},
      viewer_permissions: %{
        type: :object,
        description: "Permissions for the current viewer (authenticated user) on this issue",
        properties: %{
          can_edit: %{type: :boolean, description: "Whether the viewer can edit this issue"},
          can_close: %{type: :boolean, description: "Whether the viewer can close this issue"},
          can_reopen: %{type: :boolean, description: "Whether the viewer can reopen this issue"},
          can_delete: %{type: :boolean, description: "Whether the viewer can delete this issue"}
        }
      }
    }
  })
end
