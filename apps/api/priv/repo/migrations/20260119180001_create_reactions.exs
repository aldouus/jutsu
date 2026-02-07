defmodule Jutsu.Repo.Migrations.CreateReactions do
  use Ecto.Migration

  def change do
    create table(:reactions, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :emoji, :string, null: false
      add :user_id, references(:users, on_delete: :delete_all, type: :binary_id), null: false
      add :review_comment_id, references(:review_comments, on_delete: :delete_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:reactions, [:user_id])
    create index(:reactions, [:review_comment_id])
    create unique_index(:reactions, [:user_id, :review_comment_id, :emoji], name: :reactions_unique_per_user_comment_emoji)
  end
end
