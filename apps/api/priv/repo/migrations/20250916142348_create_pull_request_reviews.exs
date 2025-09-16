defmodule Jutsu.Repo.Migrations.CreatePullRequestReviews do
  use Ecto.Migration

  def change do
    create table(:pull_request_reviews, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :state, :string
      add :pull_request_id, references(:pull_requests, on_delete: :delete_all, type: :binary_id)
      add :reviewer_id, references(:users, on_delete: :nilify_all, type: :binary_id)
      add :comment_file_id, references(:files, on_delete: :nilify_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:pull_request_reviews, [:pull_request_id])
    create index(:pull_request_reviews, [:reviewer_id])
    create index(:pull_request_reviews, [:comment_file_id])

    create constraint(:pull_request_reviews, :state_must_be_valid,
             check: "state IN ('commented','approved','changes_requested','dismissed')"
           )
  end
end
