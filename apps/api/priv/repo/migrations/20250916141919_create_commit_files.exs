defmodule Jutsu.Repo.Migrations.CreateCommitFiles do
  use Ecto.Migration

  def change do
    create table(:commit_files, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :commit_id, references(:commits, on_delete: :delete_all, type: :binary_id)
      add :file_id, references(:files, on_delete: :delete_all, type: :binary_id)
      add :blob_id, references(:blobs, on_delete: :delete_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:commit_files, [:commit_id])
    create index(:commit_files, [:file_id])
    create index(:commit_files, [:blob_id])
    create unique_index(:commit_files, [:commit_id, :file_id])
  end
end
