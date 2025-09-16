defmodule Jutsu.RBAC.UserRole do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "user_roles" do
    field :scope_id, Ecto.UUID
    field :scope_type, :string
    field :granted_at, :utc_datetime_usec
    field :user_id, :binary_id
    field :role_id, :binary_id
    field :granted_by, :binary_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(user_role, attrs) do
    user_role
    |> cast(attrs, [:scope_type, :scope_id, :granted_at])
    |> validate_required([:scope_type, :scope_id, :granted_at])
  end
end
