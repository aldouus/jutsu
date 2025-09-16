defmodule Jutsu.Accounts.Team do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "teams" do
    field :name, :string
    field :slug, :string
    field :email, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(team, attrs) do
    team
    |> cast(attrs, [:name, :slug, :email])
    |> validate_required([:name, :slug, :email])
    |> unique_constraint(:email)
    |> unique_constraint(:slug)
  end
end
