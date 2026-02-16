defmodule JutsuWeb.Schemas.Repos.Commits.CommitSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      message: %{type: :string},
      sha: %{
        type: :string,
        description: "Git commit hash (revision) - changes when commit is amended"
      },
      change_id: %{
        type: :string,
        description: "JJ change ID (stable) - persists across amendments"
      },
      committed_at: %{type: :string, format: :"date-time"},
      author: %{
        type: :object,
        nullable: true,
        description:
          "Author info - includes id/username when linked to a user, or name/email from git signature",
        properties: %{
          id: %{type: :string, format: :uuid, description: "User ID (when linked)"},
          username: %{type: :string, description: "Username (when linked)"},
          email: %{type: :string, format: :email},
          name: %{type: :string, description: "Git author name (when not linked to a user)"},
          first_name: %{type: :string, description: "First name (when linked to a user)"},
          last_name: %{type: :string, description: "Last name (when linked to a user)"},
          avatar_urls: %{
            type: :object,
            nullable: true,
            description: "Avatar image URLs keyed by size",
            additionalProperties: %{type: :string}
          }
        }
      }
    }
  })
end
