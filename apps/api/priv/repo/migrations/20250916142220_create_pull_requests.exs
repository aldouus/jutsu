defmodule Jutsu.Repo.Migrations.CreatePullRequests do
  use Ecto.Migration

  def change do
    create table(:pull_requests, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :title, :string
      add :status, :string
      add :merged_at, :utc_datetime_usec
      add :closed_at, :utc_datetime_usec
      add :repository_id, references(:repositories, on_delete: :delete_all, type: :binary_id)
      add :description_file_id, references(:files, on_delete: :nilify_all, type: :binary_id)
      add :source_branch_id, references(:branches, on_delete: :nilify_all, type: :binary_id)
      add :target_branch_id, references(:branches, on_delete: :nilify_all, type: :binary_id)
      add :author_id, references(:users, on_delete: :nilify_all, type: :binary_id)
      add :merged_by, references(:users, on_delete: :nilify_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:pull_requests, [:repository_id])
    create index(:pull_requests, [:description_file_id])
    create index(:pull_requests, [:source_branch_id])
    create index(:pull_requests, [:target_branch_id])
    create index(:pull_requests, [:author_id])
    create index(:pull_requests, [:merged_by])

    create constraint(:pull_requests, :status_must_be_valid,
             check: "status IN ('open','merged','closed')"
           )
  end
end
