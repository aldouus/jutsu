defmodule Jutsu.Repo.Migrations.AddCommitCountToBookmarks do
  use Ecto.Migration

  def change do
    alter table(:bookmarks) do
      add :commit_count, :integer
    end
  end
end
