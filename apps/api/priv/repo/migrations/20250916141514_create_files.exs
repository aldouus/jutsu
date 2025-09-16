defmodule Jutsu.Repo.Migrations.CreateFiles do
  use Ecto.Migration

  def change do
    create table(:files, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :path, :string
      add :repository_id, references(:repositories, on_delete: :delete_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:files, [:repository_id])
    create unique_index(:files, [:repository_id, :path])
  end
end
