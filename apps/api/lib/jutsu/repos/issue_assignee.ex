defmodule Jutsu.Repos.IssueAssignee do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "issue_assignees" do

    field :user_id, :binary_id
    field :issue_id, :binary_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(issue_assignee, attrs) do
    issue_assignee
    |> cast(attrs, [:user_id, :issue_id])
    |> validate_required([:user_id, :issue_id])
  end
end
