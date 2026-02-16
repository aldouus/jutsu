defmodule Jutsu.Repo.Migrations.CreateRepositoryStars do
  use Ecto.Migration

  def change do
    create table(:repository_stars, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, on_delete: :delete_all, type: :binary_id), null: false
      add :repository_id, references(:repositories, on_delete: :delete_all, type: :binary_id),
        null: false

      timestamps(type: :utc_datetime)
    end

    create index(:repository_stars, [:user_id])
    create index(:repository_stars, [:repository_id])
    create unique_index(:repository_stars, [:repository_id, :user_id])

    alter table(:repositories) do
      add :stars_count, :integer, default: 0, null: false
    end
  end
end
