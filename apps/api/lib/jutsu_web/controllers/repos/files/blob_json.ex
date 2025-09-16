defmodule JutsuWeb.BlobJSON do
  alias Jutsu.Repos.Blob

  @doc """
  Renders a list of blobs.
  """
  def index(%{blobs: blobs}) do
    %{data: for(blob <- blobs, do: data(blob))}
  end

  @doc """
  Renders a single blob.
  """
  def show(%{blob: blob}) do
    %{data: data(blob)}
  end

  defp data(%Blob{} = blob) do
    %{
      id: blob.id,
      r2_key: blob.r2_key,
      size: blob.size,
      sha: blob.sha
    }
  end
end
