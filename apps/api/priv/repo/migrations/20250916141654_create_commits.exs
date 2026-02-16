defmodule Jutsu.Repo.Migrations.CreateCommits do
  use Ecto.Migration

  def change do
    create table(:commits, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :sha, :string
      add :message, :text
      add :committed_at, :utc_datetime_usec
      add :repository_id, references(:repositories, on_delete: :delete_all, type: :binary_id)
      add :author_id, references(:users, on_delete: :nilify_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create unique_index(:commits, [:sha])
    create index(:commits, [:repository_id])
    create index(:commits, [:author_id])
  end
end
