defmodule JutsuWeb.BranchJSON do
  alias Jutsu.Repos.Branch

  @doc """
  Renders a list of branches.
  """
  def index(%{branches: branches} = _assigns) do
    for(branch <- branches, do: data(branch))
  end

  @doc """
  Renders a single branch.
  """
  def show(%{branch: branch}) do
    data(branch)
  end

  defp data(%Branch{} = branch) do
    %{
      id: branch.id,
      name: branch.name
    }
  end
end
