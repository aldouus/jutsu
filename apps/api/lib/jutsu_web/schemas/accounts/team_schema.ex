defmodule JutsuWeb.Schemas.Accounts.TeamSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      name: %{type: :string},
      slug: %{type: :string},
      email: %{type: :string, format: :email},
      avatar_urls: %{
        type: :object,
        nullable: true,
        additionalProperties: %{type: :string, format: :uri}
      },
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
