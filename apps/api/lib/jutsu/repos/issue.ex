defmodule Jutsu.Repos.Issue do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "issues" do
    field :status, :string
    field :title, :string
    field :closed_at, :utc_datetime_usec
    field :repository_id, :binary_id
    field :description_file_id, :binary_id
    field :author_id, :binary_id
    field :external_author_name, :string
    field :number, :integer

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(issue, attrs) do
    issue
    |> cast(attrs, [
      :title,
      :status,
      :closed_at,
      :repository_id,
      :author_id,
      :external_author_name,
      :number
    ])
    |> validate_required([:title, :status, :repository_id])
    |> unique_constraint([:repository_id, :number])
  end

  def update_changeset(issue, attrs) do
    issue
    |> cast(attrs, [:title, :status, :closed_at, :description_file_id])
    |> validate_required([:title, :status])
  end
end
