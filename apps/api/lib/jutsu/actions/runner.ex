defmodule Jutsu.Actions.Runner do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "action_runners" do
    field :uuid, :string
    field :name, :string
    field :token_hash, :binary
    field :token_salt, :binary
    field :labels, {:array, :string}, default: []
    field :version, :string
    field :status, :string, default: "offline"
    field :last_online_at, :utc_datetime
    field :ephemeral, :boolean, default: false
    field :owner_type, :string
    field :owner_id, :binary_id

    timestamps(type: :utc_datetime)
  end

  def changeset(runner, attrs) do
    runner
    |> cast(attrs, [:uuid, :name, :token_hash, :token_salt, :labels, :version, :status, :last_online_at, :ephemeral, :owner_type, :owner_id])
    |> validate_required([:uuid, :name, :token_hash, :token_salt, :owner_type])
    |> validate_inclusion(:status, ~w(offline idle active))
    |> validate_inclusion(:owner_type, ~w(system repository user))
    |> unique_constraint(:uuid)
  end

  def status_changeset(runner, attrs) do
    runner
    |> cast(attrs, [:status, :last_online_at])
    |> validate_inclusion(:status, ~w(offline idle active))
  end

  def declare_changeset(runner, attrs) do
    runner
    |> cast(attrs, [:labels, :version])
  end
end
