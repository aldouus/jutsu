defmodule Jutsu.Repo.Migrations.AddPushedByIdToCommits do
  use Ecto.Migration

  def change do
    alter table(:commits) do
      add :pushed_by_id, references(:users, on_delete: :nilify_all, type: :binary_id)
    end

    create index(:commits, [:pushed_by_id])
  end
end
