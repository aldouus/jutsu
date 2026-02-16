defmodule Jutsu.Repos.CommitParent do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "commit_parents" do

    field :commit_id, :binary_id
    field :parent_commit_id, :binary_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(commit_parent, attrs) do
    commit_parent
    |> cast(attrs, [:commit_id, :parent_commit_id])
    |> validate_required([:commit_id, :parent_commit_id])
  end
end
