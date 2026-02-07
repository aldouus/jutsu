defmodule JutsuWeb.FileJSON do
  alias Jutsu.Repos.File

  @doc """
  Renders a list of files.
  """
  def index(%{files: files, blob_map: blob_map}) do
    %{data: for(file <- files, do: data(file, blob_map))}
  end

  def index(%{files: files}) do
    %{data: for(file <- files, do: data(file, %{}))}
  end

  @doc """
  Renders a single file.
  """
  def show(%{file: file}) do
    %{data: data(file, %{})}
  end

  defp data(%File{} = file, blob_map) do
    %{
      id: file.id,
      path: file.path,
      blob_id: Map.get(blob_map, file.id)
    }
  end
end
