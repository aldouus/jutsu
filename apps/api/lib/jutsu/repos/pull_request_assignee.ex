defmodule Jutsu.Repos.PullRequestAssignee do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "pull_request_assignees" do

    field :user_id, :binary_id
    field :pull_request_id, :binary_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(pull_request_assignee, attrs) do
    pull_request_assignee
    |> cast(attrs, [:user_id, :pull_request_id])
    |> validate_required([:user_id, :pull_request_id])
  end
end
