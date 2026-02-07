defmodule Jutsu.Repos.Repository do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "repositories" do
    field :name, :string
    field :description, :string
    field :url, :string
    field :visibility, Ecto.Enum, values: [:public, :private]
    field :owner_user_id, :binary_id
    field :owner_team_id, :binary_id
    field :default_bookmark_id, :binary_id
    field :stars_count, :integer, default: 0

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(repository, attrs) do
    repository
    |> cast(attrs, [
      :name,
      :description,
      :url,
      :visibility,
      :owner_user_id,
      :owner_team_id
    ])
    |> validate_required([:name, :visibility, :url])
    |> check_constraint(:visibility,
      name: :repositories_visibility_check,
      message: "must be public or private"
    )
    |> unique_constraint(:url, name: :repositories_url_index)
    |> unique_constraint([:owner_user_id, :name],
      name: :repositories_owner_user_id_name_index,
      error_key: :name
    )
    |> unique_constraint([:owner_team_id, :name],
      name: :repositories_owner_team_id_name_index,
      error_key: :name
    )
    |> check_constraint(:owner_user_id, name: :repositories_owner_xor_check)
  end
end
