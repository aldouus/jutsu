defmodule JutsuWeb.Schemas.Accounts.TeamMemberSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      team_id: %{type: :string, format: :uuid},
      user_id: %{type: :string, format: :uuid},
      invited_by: %{type: :string, format: :uuid, nullable: true},
      joined_at: %{type: :string, format: :"date-time", nullable: true},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
