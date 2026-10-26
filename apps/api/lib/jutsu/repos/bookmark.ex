defmodule Jutsu.Repos.Bookmark do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "bookmarks" do
    field :name, :string
    field :repository_id, :binary_id
    field :head_commit_id, :binary_id
    field :commit_count, :integer

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(bookmark, attrs) do
    bookmark
    |> cast(attrs, [:name, :repository_id, :head_commit_id, :commit_count])
    |> validate_required([:name])
  end

  def update_changeset(bookmark, attrs) do
    bookmark
    |> cast(attrs, [:name, :head_commit_id, :commit_count])
    |> validate_required([:name])
  end
end
