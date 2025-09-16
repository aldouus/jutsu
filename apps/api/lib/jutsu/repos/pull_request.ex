defmodule Jutsu.Repos.PullRequest do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "pull_requests" do
    field :status, :string
    field :title, :string
    field :merged_at, :utc_datetime_usec
    field :closed_at, :utc_datetime_usec
    field :repository_id, :binary_id
    field :description_file_id, :binary_id
    field :source_branch_id, :binary_id
    field :target_branch_id, :binary_id
    field :author_id, :binary_id
    field :merged_by, :binary_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(pull_request, attrs) do
    pull_request
    |> cast(attrs, [:title, :status, :merged_at, :closed_at])
    |> validate_required([:title, :status, :merged_at, :closed_at])
  end
end
