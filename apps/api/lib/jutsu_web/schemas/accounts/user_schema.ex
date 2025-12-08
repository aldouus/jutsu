defmodule JutsuWeb.Schemas.Accounts.UserSchema do
  @moduledoc """
  OpenAPI schema for User responses
  """
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      first_name: %{type: :string},
      last_name: %{type: :string},
      username: %{type: :string},
      email: %{type: :string, format: :email},
      email_verified: %{type: :boolean},
      totp_enabled: %{type: :boolean},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
