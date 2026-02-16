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
    |> cast(attrs, [:scope_type, :scope_id, :granted_at, :user_id, :role_id, :granted_by])
    |> validate_required([:scope_type, :granted_at, :user_id, :role_id])
    |> validate_scope_id_required()
  end

  defp validate_scope_id_required(%Ecto.Changeset{} = cs) do
    case get_field(cs, :scope_type) do
      "system" -> cs
      _ -> validate_required(cs, [:scope_id])
    end
  end
end
