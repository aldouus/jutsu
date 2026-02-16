defmodule Jutsu.Repo.Migrations.CreateBlobs do
  use Ecto.Migration

  def change do
    create table(:blobs, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :r2_key, :string
      add :size, :float
      add :sha, :string

      timestamps(type: :utc_datetime)
    end

    create unique_index(:blobs, [:sha])
    create unique_index(:blobs, [:r2_key])
  end
end
