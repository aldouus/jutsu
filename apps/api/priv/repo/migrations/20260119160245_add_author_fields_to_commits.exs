defmodule Jutsu.Repo.Migrations.AddAuthorFieldsToCommits do
  use Ecto.Migration

  def change do
    alter table(:commits) do
      add :author_name, :string
      add :author_email, :string
    end
  end
end
