defmodule Jutsu.Repo.Migrations.AddChangeIdToReviewComments do
  use Ecto.Migration

  def change do
    alter table(:review_comments) do
      add :change_id, :string
    end
  end
end
