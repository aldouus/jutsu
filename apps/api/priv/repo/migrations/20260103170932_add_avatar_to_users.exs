defmodule Jutsu.Repo.Migrations.AddAvatarToUsers do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :avatar_uploaded_at, :utc_datetime
    end

    create index(:users, [:avatar_uploaded_at])
  end
end
