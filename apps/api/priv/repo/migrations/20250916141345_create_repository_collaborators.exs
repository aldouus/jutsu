defmodule Jutsu.Repo.Migrations.CreateRepositoryCollaborators do
  use Ecto.Migration

  def change do
    create table(:repository_collaborators, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :subject_type, :string
      add :subject_id, :uuid
      add :granted_at, :utc_datetime_usec
      add :repository_id, references(:repositories, on_delete: :delete_all, type: :binary_id)
      add :role_id, references(:roles, on_delete: :delete_all, type: :binary_id)
      add :granted_by, references(:users, on_delete: :nilify_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:repository_collaborators, [:repository_id])
    create index(:repository_collaborators, [:role_id])
    create index(:repository_collaborators, [:granted_by])
    create unique_index(:repository_collaborators, [:repository_id, :subject_type, :subject_id])

    create constraint(:repository_collaborators, :subject_type_must_be_user_or_team,
             check: "subject_type IN ('user','team')"
           )
  end
end
