defmodule Jutsu.Actions.Variables do
  import Ecto.Query
  alias Jutsu.Repo
  alias Jutsu.Actions.Variable

  def list_variables(owner_type, owner_id) do
    from(v in Variable,
      where: v.owner_type == ^owner_type,
      where: v.owner_id == ^owner_id,
      order_by: [asc: v.name]
    )
    |> Repo.all()
  end

  def get_variable(owner_type, owner_id, name) do
    Repo.get_by(Variable, owner_type: owner_type, owner_id: owner_id, name: name)
  end

  def create_variable(attrs) do
    %Variable{}
    |> Variable.changeset(attrs)
    |> Repo.insert()
  end

  def update_variable(%Variable{} = variable, attrs) do
    variable
    |> Variable.changeset(attrs)
    |> Repo.update()
  end

  def delete_variable(owner_type, owner_id, name) do
    case Repo.get_by(Variable, owner_type: owner_type, owner_id: owner_id, name: name) do
      nil -> {:error, :not_found}
      variable -> Repo.delete(variable)
    end
  end

  def get_variables_map(owner_type, owner_id) do
    list_variables(owner_type, owner_id)
    |> Enum.map(fn v -> {v.name, v.value} end)
    |> Map.new()
  end
end
