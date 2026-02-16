defmodule JutsuWeb.UserPreferenceJSON do
  alias Jutsu.Accounts.UserPreference

  def show(%{preference: preference}) do
    %{data: data(preference)}
  end

  defp data(%UserPreference{} = preference) do
    %{
      id: preference.id,
      user_id: preference.user_id,
      bottom_bar_display_mode: preference.bottom_bar_display_mode,
      show_private_contributions: preference.show_private_contributions,
      inserted_at: preference.inserted_at,
      updated_at: preference.updated_at
    }
  end
end
