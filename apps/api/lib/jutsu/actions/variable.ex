defmodule Jutsu.Actions.Variable do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "action_variables" do
    field :name, :string
    field :value, :string
    field :owner_type, :string
    field :owner_id, :binary_id

    timestamps(type: :utc_datetime)
  end

  def changeset(variable, attrs) do
    variable
    |> cast(attrs, [:name, :value, :owner_type, :owner_id])
    |> validate_required([:name, :value, :owner_type])
    |> validate_inclusion(:owner_type, ~w(system repository user))
    |> unique_constraint([:owner_type, :owner_id, :name], name: :action_variables_scope_name_unique)
  end
end
