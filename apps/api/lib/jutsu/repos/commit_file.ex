defmodule Jutsu.Repos.CommitFile do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "commit_files" do

    field :commit_id, :binary_id
    field :file_id, :binary_id
    field :blob_id, :binary_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(commit_file, attrs) do
    commit_file
    |> cast(attrs, [])
    |> validate_required([])
  end
end
