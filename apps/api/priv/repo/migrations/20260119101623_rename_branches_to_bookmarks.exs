defmodule Jutsu.Repo.Migrations.RenameBranchesToBookmarks do
  use Ecto.Migration

  def change do
    # Rename table
    rename table(:branches), to: table(:bookmarks)

    # Rename foreign key columns in repositories
    rename table(:repositories), :default_branch_id, to: :default_bookmark_id

    # Rename foreign key columns in pull_requests
    rename table(:pull_requests), :source_branch_id, to: :source_bookmark_id
    rename table(:pull_requests), :target_branch_id, to: :target_bookmark_id
  end
end
