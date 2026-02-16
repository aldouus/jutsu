defmodule JutsuWeb.CommitParentJSON do
  alias Jutsu.Repos.CommitParent

  @doc """
  Renders a list of commit_parents.
  """
  def index(%{commit_parents: commit_parents}) do
    %{data: for(commit_parent <- commit_parents, do: data(commit_parent))}
  end

  @doc """
  Renders a single commit_parent.
  """
  def show(%{commit_parent: commit_parent}) do
    %{data: data(commit_parent)}
  end

  defp data(%CommitParent{} = commit_parent) do
    %{
      id: commit_parent.id
    }
  end
end
