defmodule Jutsu.Repo.Migrations.AddCommitPaginationIndexes do
  use Ecto.Migration

  @disable_ddl_transaction true
  @disable_migration_lock true

  def change do
    # Covers ORDER BY committed_at DESC, inserted_at DESC, id DESC
    # filtered by repository_id — the hot path for paginated commit listing
    create index(:commits, [:repository_id, :committed_at, :inserted_at, :id],
      name: "idx_commits_repo_pagination",
      concurrently: true
    )
  end
end
