defmodule JutsuWeb.FileJSON do
  alias Jutsu.Repos.File

  @doc """
  Renders a list of files.
  """
  def index(%{files: files, blob_map: blob_map} = assigns) do
    %{data: for(file <- files, do: data(file, blob_map))}
    |> maybe_cursor(assigns)
  end

  def index(%{files: files} = assigns) do
    %{data: for(file <- files, do: data(file, %{}))}
    |> maybe_cursor(assigns)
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

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end

  defp maybe_cursor(payload, _), do: payload
end
