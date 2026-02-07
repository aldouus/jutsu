defmodule Jutsu.Repo.Migrations.CreateReviewComments do
  use Ecto.Migration

  def change do
    create table(:review_comments, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :body, :text, null: false
      add :file_path, :string
      add :line_number, :integer
      add :commit_sha, :string
      add :pull_request_id, references(:pull_requests, on_delete: :delete_all, type: :binary_id), null: false
      add :review_id, references(:pull_request_reviews, on_delete: :nilify_all, type: :binary_id)
      add :author_id, references(:users, on_delete: :delete_all, type: :binary_id), null: false

      timestamps(type: :utc_datetime)
    end

    create index(:review_comments, [:pull_request_id])
    create index(:review_comments, [:review_id])
    create index(:review_comments, [:author_id])
    create index(:review_comments, [:pull_request_id, :file_path])
  end
end
