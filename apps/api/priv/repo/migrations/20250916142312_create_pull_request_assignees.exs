defmodule Jutsu.Repo.Migrations.CreatePullRequestAssignees do
  use Ecto.Migration

  def change do
    create table(:pull_request_assignees, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, on_delete: :delete_all, type: :binary_id)
      add :pull_request_id, references(:pull_requests, on_delete: :delete_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:pull_request_assignees, [:user_id])
    create index(:pull_request_assignees, [:pull_request_id])
    create unique_index(:pull_request_assignees, [:pull_request_id, :user_id])
  end
end
