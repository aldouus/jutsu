defmodule Jutsu.Accounts.UserPreference do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "user_preferences" do
    field(:bottom_bar_display_mode, :string, default: "text_and_icons")
    field(:show_private_contributions, :boolean, default: false)

    belongs_to(:user, Jutsu.Accounts.User)

    timestamps(type: :utc_datetime)
  end

  @valid_display_modes ~w(text_only text_and_icons icons_only)

  def changeset(preference, attrs) do
    preference
    |> cast(attrs, [:bottom_bar_display_mode, :show_private_contributions])
    |> validate_inclusion(:bottom_bar_display_mode, @valid_display_modes)
  end
end
