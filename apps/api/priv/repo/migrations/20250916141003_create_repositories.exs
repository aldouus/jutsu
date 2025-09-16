defmodule Jutsu.Repo.Migrations.CreateRepositories do
  use Ecto.Migration

  def change do
    create table(:repositories, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string
      add :description, :text
      add :url, :string
      add :visibility, :string
      add :owner_user_id, references(:users, on_delete: :nilify_all, type: :binary_id)
      add :owner_team_id, references(:teams, on_delete: :nilify_all, type: :binary_id)
      # Add default_branch_id after branches table exists in a later migration

      timestamps(type: :utc_datetime)
    end

    create unique_index(:repositories, [:owner_user_id, :name],
             where: "owner_user_id IS NOT NULL"
           )

    create unique_index(:repositories, [:owner_team_id, :name],
             where: "owner_team_id IS NOT NULL"
           )

    create index(:repositories, [:owner_user_id])
    create index(:repositories, [:owner_team_id])
  end
end
