defmodule Jutsu.Accounts.Team do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "teams" do
    field :name, :string
    field :slug, :string
    field :email, :string

    field :avatar_uploaded_at, :utc_datetime

    timestamps(type: :utc_datetime)
  end

  def avatar_urls(%__MODULE__{avatar_uploaded_at: nil}), do: nil

  def avatar_urls(%__MODULE__{id: id, avatar_uploaded_at: _}) do
    Jutsu.Avatars.generate_urls(:team, id)
  end

  @doc false
  def changeset(team, attrs) do
    team
    |> cast(attrs, [:name, :slug, :email])
    |> validate_required([:name, :slug, :email])
    |> unique_constraint(:email)
    |> unique_constraint(:slug)
  end

  def avatar_changeset(team, attrs) do
    team
    |> cast(attrs, [:avatar_uploaded_at])
  end
end
