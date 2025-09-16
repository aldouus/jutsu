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

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(issue, attrs) do
    issue
    |> cast(attrs, [:title, :status, :closed_at])
    |> validate_required([:title, :status, :closed_at])
  end
end
