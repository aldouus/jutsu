defmodule Jutsu.Repos.ReviewComment do
  use Ecto.Schema
  import Ecto.Changeset

  alias Jutsu.Repos.{PullRequest, PullRequestReview}
  alias Jutsu.Accounts.User

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "review_comments" do
    field :body, :string
    field :file_path, :string
    field :line_number, :integer
    field :commit_sha, :string
    field :change_id, :string

    belongs_to :pull_request, PullRequest
    belongs_to :review, PullRequestReview, foreign_key: :review_id
    belongs_to :author, User, foreign_key: :author_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(review_comment, attrs) do
    review_comment
    |> cast(attrs, [:body, :file_path, :line_number, :commit_sha, :change_id, :pull_request_id, :review_id, :author_id])
    |> validate_required([:body, :pull_request_id, :author_id])
    |> validate_number(:line_number, greater_than: 0)
    |> foreign_key_constraint(:pull_request_id)
    |> foreign_key_constraint(:review_id)
    |> foreign_key_constraint(:author_id)
  end
end
