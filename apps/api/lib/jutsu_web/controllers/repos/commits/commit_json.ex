defmodule JutsuWeb.CommitJSON do
  alias Jutsu.Repos.Commit

  @doc """
  Renders a list of commits.
  """
  def index(%{commits: commits}) do
    %{data: for(commit <- commits, do: data(commit))}
  end

  @doc """
  Renders a single commit.
  """
  def show(%{commit: commit}) do
    %{data: data(commit)}
  end

  defp data(%Commit{} = commit) do
    %{
      id: commit.id,
      sha: commit.sha,
      change_id: commit.change_id,
      message: commit.message,
      committed_at: commit.committed_at
    }
  end
end
