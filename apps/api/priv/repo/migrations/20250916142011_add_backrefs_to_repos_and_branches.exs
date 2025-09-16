defmodule Jutsu.Repo.Migrations.AddBackrefsToReposAndBranches do
  use Ecto.Migration

  def change do
    alter table(:branches) do
      add :head_commit_id, references(:commits, on_delete: :nilify_all, type: :binary_id)
    end

    create index(:branches, [:head_commit_id])

    alter table(:repositories) do
      add :default_branch_id, references(:branches, on_delete: :nilify_all, type: :binary_id)
    end

    create index(:repositories, [:default_branch_id])
  end
end
