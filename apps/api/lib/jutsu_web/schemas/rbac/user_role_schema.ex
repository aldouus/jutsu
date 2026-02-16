defmodule JutsuWeb.Schemas.RBAC.UserRoleSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      scope_id: %{type: :string, format: :uuid},
      scope_type: %{type: :string},
      granted_at: %{type: :string, format: :"date-time"},
      user_id: %{type: :string, format: :uuid},
      role_id: %{type: :string, format: :uuid},
      granted_by: %{type: :string, format: :uuid},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
