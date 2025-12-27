defmodule Jutsu.Repo.Migrations.AddAvatarToTeams do
  use Ecto.Migration

  def change do
    alter table(:teams) do
      add :avatar_uploaded_at, :utc_datetime
    end

    create index(:teams, [:avatar_uploaded_at])
  end
end
