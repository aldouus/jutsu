defmodule JutsuWeb.Schemas.Repos.Bookmarks.BookmarkSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    description: "A bookmark (JJ terminology for git branch)",
    properties: %{
      id: %{type: :string, format: :uuid},
      name: %{type: :string, description: "Bookmark name"},
      repository_id: %{type: :string, format: :uuid},
      head_commit_id: %{type: :string, format: :uuid},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
