defmodule Jutsu.Repos.PullRequestReview do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "pull_request_reviews" do
    field :state, :string
    field :pull_request_id, :binary_id
    field :reviewer_id, :binary_id
    field :comment_file_id, :binary_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(pull_request_review, attrs) do
    pull_request_review
    |> cast(attrs, [:state, :pull_request_id, :reviewer_id, :comment_file_id])
    |> validate_required([:state, :pull_request_id])
  end

  def update_changeset(pull_request_review, attrs) do
    pull_request_review
    |> cast(attrs, [:state, :comment_file_id])
    |> validate_required([:state])
  end
end
