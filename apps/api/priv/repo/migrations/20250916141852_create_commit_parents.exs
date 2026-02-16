defmodule Jutsu.Repo.Migrations.CreateCommitParents do
  use Ecto.Migration

  def change do
    create table(:commit_parents, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :commit_id, references(:commits, on_delete: :delete_all, type: :binary_id)
      add :parent_commit_id, references(:commits, on_delete: :delete_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:commit_parents, [:commit_id])
    create index(:commit_parents, [:parent_commit_id])
    create unique_index(:commit_parents, [:commit_id, :parent_commit_id])
  end
end
