defmodule Jutsu.Actions.RunnerToken do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "action_runner_tokens" do
    field :token_hash, :binary
    field :owner_type, :string
    field :owner_id, :binary_id
    field :used_at, :utc_datetime
    field :expires_at, :utc_datetime

    belongs_to :created_by, Jutsu.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(token, attrs) do
    token
    |> cast(attrs, [:token_hash, :owner_type, :owner_id, :created_by_id, :expires_at])
    |> validate_required([:token_hash, :owner_type, :expires_at])
    |> validate_inclusion(:owner_type, ~w(system repository user))
  end

  def use_changeset(token) do
    token
    |> change(%{used_at: DateTime.utc_now() |> DateTime.truncate(:second)})
  end
end
