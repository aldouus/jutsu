defmodule Jutsu.Repo.Migrations.CreateTeamMembers do
  use Ecto.Migration

  def change do
    create table(:team_members, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :joined_at, :utc_datetime_usec
      add :team_id, references(:teams, on_delete: :delete_all, type: :binary_id)
      add :user_id, references(:users, on_delete: :delete_all, type: :binary_id)
      add :invited_by, references(:users, on_delete: :nilify_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:team_members, [:team_id])
    create index(:team_members, [:user_id])
    create index(:team_members, [:invited_by])
    create unique_index(:team_members, [:team_id, :user_id])
  end
end
