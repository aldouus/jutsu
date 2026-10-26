defmodule Jutsu.Repos.File do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "files" do
    field :path, :string
    field :repository_id, :binary_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(file, attrs) do
    file
    |> cast(attrs, [:path, :repository_id])
    |> validate_required([:path, :repository_id])
  end

  def update_changeset(file, attrs) do
    file
    |> cast(attrs, [:path])
    |> validate_required([:path])
  end
end
