defmodule Jutsu.Repo.Migrations.AddChangeIdToCommits do
  use Ecto.Migration

  def change do
    alter table(:commits) do
      add :change_id, :string
    end

    create unique_index(:commits, [:change_id])
  end
end
