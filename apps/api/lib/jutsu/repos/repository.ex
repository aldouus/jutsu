defmodule Jutsu.Repos.Repository do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "repositories" do
    field :name, :string
    field :description, :string
    field :url, :string
    field :visibility, :string
    field :owner_user_id, :binary_id
    field :owner_team_id, :binary_id
    field :default_branch_id, :binary_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(repository, attrs) do
    repository
    |> cast(attrs, [:name, :description, :url, :visibility])
    |> validate_required([:name, :description, :url, :visibility])
  end
end
