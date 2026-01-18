defmodule Jutsu.Repos.RepositoryStar do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "repository_stars" do
    field :user_id, :binary_id
    field :repository_id, :binary_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(repository_star, attrs) do
    repository_star
    |> cast(attrs, [:user_id, :repository_id])
    |> validate_required([:user_id, :repository_id])
    |> unique_constraint([:repository_id, :user_id],
      name: :repository_stars_repository_id_user_id_index,
      message: "already starred"
    )
  end
end
