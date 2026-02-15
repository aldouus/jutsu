defmodule JutsuWeb.Schemas.Accounts.UserPreferenceSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      user_id: %{type: :string, format: :uuid},
      bottom_bar_display_mode: %{
        type: :string,
        enum: ["text_only", "text_and_icons", "icons_only"]
      },
      show_private_contributions: %{type: :boolean},
      inserted_at: %{type: :string, format: :"date-time"},
      updated_at: %{type: :string, format: :"date-time"}
    }
  })
end
