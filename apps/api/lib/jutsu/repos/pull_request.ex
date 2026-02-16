defmodule Jutsu.Repos.PullRequest do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "pull_requests" do
    field :number, :integer
    field :status, :string
    field :title, :string
    field :merged_at, :utc_datetime_usec
    field :closed_at, :utc_datetime_usec
    field :repository_id, :binary_id
    field :description_file_id, :binary_id
    field :source_bookmark_id, :binary_id
    field :target_bookmark_id, :binary_id
    field :author_id, :binary_id
    field :merged_by, :binary_id
    field :external_author_name, :string
    field :source_branch_name, :string
    field :target_branch_name, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(pull_request, attrs) do
    pull_request
    |> cast(attrs, [:title, :status, :merged_at, :closed_at, :external_author_name, :source_branch_name, :target_branch_name])
    |> validate_required([:title, :status])
  end

  @doc false
  def create_changeset(pull_request, attrs) do
    pull_request
    |> cast(attrs, [
      :number,
      :title,
      :status,
      :repository_id,
      :source_bookmark_id,
      :target_bookmark_id,
      :author_id,
      :external_author_name,
      :source_branch_name,
      :target_branch_name
    ])
    |> validate_required([:number, :title, :status, :repository_id])
    |> unique_constraint([:repository_id, :number])
  end

  @doc false
  def import_changeset(pull_request, attrs) do
    pull_request
    |> cast(attrs, [
      :number,
      :title,
      :status,
      :repository_id,
      :source_bookmark_id,
      :target_bookmark_id,
      :author_id,
      :external_author_name,
      :source_branch_name,
      :target_branch_name,
      :merged_at,
      :closed_at
    ])
    |> validate_required([:number, :title, :status, :repository_id])
    |> unique_constraint([:repository_id, :number])
  end

  @doc false
  def merge_changeset(pull_request, attrs) do
    pull_request
    |> cast(attrs, [:status, :merged_at, :merged_by])
    |> validate_required([:status, :merged_at, :merged_by])
  end
end
