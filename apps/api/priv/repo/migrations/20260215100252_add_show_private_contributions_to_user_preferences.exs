defmodule Jutsu.Repo.Migrations.AddShowPrivateContributionsToUserPreferences do
  use Ecto.Migration

  def change do
    alter table(:user_preferences) do
      add :show_private_contributions, :boolean, default: false, null: false
    end
  end
end
