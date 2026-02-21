defmodule Jutsu.Actions.Secret do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "action_secrets" do
    field :name, :string
    field :encrypted_value, :binary
    field :encryption_iv, :binary
    field :owner_type, :string
    field :owner_id, :binary_id

    belongs_to :created_by, Jutsu.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(secret, attrs) do
    secret
    |> cast(attrs, [:name, :encrypted_value, :encryption_iv, :owner_type, :owner_id, :created_by_id])
    |> validate_required([:name, :encrypted_value, :encryption_iv, :owner_type])
    |> validate_format(:name, ~r/\A[A-Z_][A-Z0-9_]*\z/, message: "must be uppercase alphanumeric with underscores")
    |> validate_inclusion(:owner_type, ~w(system repository user))
    |> unique_constraint([:owner_type, :owner_id, :name], name: :action_secrets_scope_name_unique)
  end
end
