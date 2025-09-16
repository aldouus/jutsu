defmodule JutsuWeb.CommitFileJSON do
  alias Jutsu.Repos.CommitFile

  @doc """
  Renders a list of commit_files.
  """
  def index(%{commit_files: commit_files}) do
    %{data: for(commit_file <- commit_files, do: data(commit_file))}
  end

  @doc """
  Renders a single commit_file.
  """
  def show(%{commit_file: commit_file}) do
    %{data: data(commit_file)}
  end

  defp data(%CommitFile{} = commit_file) do
    %{
      id: commit_file.id
    }
  end
end
