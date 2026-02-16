defmodule Jutsu.Accounts.Passkey do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "passkeys" do
    belongs_to :user, Jutsu.Accounts.User
    field :credential_id, :binary
    field :public_key, :binary
    field :sign_count, :integer, default: 0
    field :aaguid, :binary
    field :name, :string
    field :last_used_at, :utc_datetime
    field :transports, {:array, :string}, default: []

    timestamps(type: :utc_datetime)
  end

  def changeset(passkey, attrs) do
    passkey
    |> cast(attrs, [:user_id, :credential_id, :public_key, :sign_count, :aaguid, :name, :last_used_at, :transports])
    |> validate_required([:user_id, :credential_id, :public_key])
    |> unique_constraint(:credential_id)
    |> foreign_key_constraint(:user_id)
  end

  def rename_changeset(passkey, attrs) do
    passkey
    |> cast(attrs, [:name])
    |> validate_required([:name])
    |> validate_length(:name, max: 100)
  end
end
