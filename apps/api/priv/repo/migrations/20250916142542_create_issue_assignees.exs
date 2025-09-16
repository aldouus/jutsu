defmodule Jutsu.Repo.Migrations.CreateIssueAssignees do
  use Ecto.Migration

  def change do
    create table(:issue_assignees, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, on_delete: :delete_all, type: :binary_id)
      add :issue_id, references(:issues, on_delete: :delete_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:issue_assignees, [:user_id])
    create index(:issue_assignees, [:issue_id])
    create unique_index(:issue_assignees, [:issue_id, :user_id])
  end
end
