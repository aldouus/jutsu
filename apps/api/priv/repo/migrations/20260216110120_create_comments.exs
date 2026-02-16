defmodule Jutsu.Repo.Migrations.CreateComments do
  use Ecto.Migration

  def change do
    create table(:comments, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :body, :text, null: false
      add :issue_id, references(:issues, type: :binary_id, on_delete: :delete_all)
      add :pull_request_id, references(:pull_requests, type: :binary_id, on_delete: :delete_all)
      add :author_id, references(:users, type: :binary_id, on_delete: :nilify_all)
      add :external_author_name, :string

      timestamps(type: :utc_datetime)
    end

    create index(:comments, [:issue_id])
    create index(:comments, [:pull_request_id])
    create index(:comments, [:author_id])

    create constraint(:comments, :comments_parent_xor_check,
      check: """
      (issue_id IS NOT NULL AND pull_request_id IS NULL) OR
      (issue_id IS NULL AND pull_request_id IS NOT NULL)
      """
    )
  end
end
