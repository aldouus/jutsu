defmodule Jutsu.Repos.Comment do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "comments" do
    field :body, :string
    field :issue_id, :binary_id
    field :pull_request_id, :binary_id
    field :author_id, :binary_id
    field :external_author_name, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(comment, attrs) do
    comment
    |> cast(attrs, [:body, :issue_id, :pull_request_id, :author_id, :external_author_name])
    |> validate_required([:body])
    |> check_constraint(:issue_id,
      name: :comments_parent_xor_check,
      message: "exactly one of issue_id or pull_request_id must be set"
    )
    |> foreign_key_constraint(:issue_id)
    |> foreign_key_constraint(:pull_request_id)
    |> foreign_key_constraint(:author_id)
  end
end
