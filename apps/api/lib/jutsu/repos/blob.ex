defmodule Jutsu.Repos.Blob do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "blobs" do
    field :size, :float
    field :sha, :string
    field :r2_key, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(blob, attrs) do
    blob
    |> cast(attrs, [:r2_key, :size, :sha])
    |> validate_required([:r2_key, :size, :sha])
  end
end
