defmodule Jutsu.Repo.Migrations.AddChangeTypeToCommitFiles do
  use Ecto.Migration

  def change do
    alter table(:commit_files) do
      add :change_type, :string, default: "modified"
      add :old_blob_id, references(:blobs, on_delete: :nilify_all, type: :binary_id)
      add :lines_added, :integer, default: 0
      add :lines_deleted, :integer, default: 0
    end

    create index(:commit_files, [:old_blob_id])
  end
end
