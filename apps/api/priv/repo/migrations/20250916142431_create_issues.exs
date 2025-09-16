defmodule Jutsu.Repo.Migrations.CreateIssues do
  use Ecto.Migration

  def change do
    create table(:issues, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :title, :string
      add :status, :string
      add :closed_at, :utc_datetime_usec
      add :repository_id, references(:repositories, on_delete: :delete_all, type: :binary_id)
      add :description_file_id, references(:files, on_delete: :nilify_all, type: :binary_id)
      add :author_id, references(:users, on_delete: :nilify_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:issues, [:repository_id])
    create index(:issues, [:description_file_id])
    create index(:issues, [:author_id])
    create constraint(:issues, :status_must_be_valid, check: "status IN ('open','closed')")
  end
end
