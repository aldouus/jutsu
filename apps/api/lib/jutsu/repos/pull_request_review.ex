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
    |> cast(attrs, [:state])
    |> validate_required([:state])
  end
end
