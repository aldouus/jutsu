defmodule JutsuWeb.BranchJSON do
  alias Jutsu.Repos.Branch

  @doc """
  Renders a list of branches.
  """
  def index(%{branches: branches} = assigns) do
    %{data: for(branch <- branches, do: data(branch))}
    |> maybe_cursor(assigns)
  end

  @doc """
  Renders a single branch.
  """
  def show(%{branch: branch}) do
    %{data: data(branch)}
  end

  defp data(%Branch{} = branch) do
    %{
      id: branch.id,
      name: branch.name
    }
  end

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end
end
