defmodule Jutsu.Repos.Reaction do
  use Ecto.Schema
  import Ecto.Changeset

  alias Jutsu.Repos.ReviewComment
  alias Jutsu.Accounts.User

  @allowed_emojis ~w(+1 -1 laugh confused heart hooray rocket eyes)

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "reactions" do
    field :emoji, :string

    belongs_to :user, User
    belongs_to :review_comment, ReviewComment

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(reaction, attrs) do
    reaction
    |> cast(attrs, [:emoji, :user_id, :review_comment_id])
    |> validate_required([:emoji, :user_id, :review_comment_id])
    |> validate_inclusion(:emoji, @allowed_emojis, message: "must be a valid emoji")
    |> foreign_key_constraint(:user_id)
    |> foreign_key_constraint(:review_comment_id)
    |> unique_constraint([:user_id, :review_comment_id, :emoji], name: :reactions_unique_per_user_comment_emoji)
  end

  def allowed_emojis, do: @allowed_emojis
end
