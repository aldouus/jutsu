defmodule Jutsu.Repo.Migrations.CreateBranches do
  use Ecto.Migration

  def change do
    create table(:branches, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string
      add :repository_id, references(:repositories, on_delete: :delete_all, type: :binary_id)
      # Add :head_commit_id after commits table exists

      timestamps(type: :utc_datetime)
    end

    create index(:branches, [:repository_id])
    # Will add index(:branches, [:head_commit_id]) after backfill migration
  end
end
