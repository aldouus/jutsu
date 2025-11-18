defmodule Jutsu.Repos.Blobs do
  @moduledoc """
  Context for managing blobs (binary large objects).
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.Blob

  @doc """
  Returns the list of blobs.
  """
  def list do
    Repo.all(Blob)
  end

  @doc """
  Gets a single blob.

  Raises `Ecto.NoResultsError` if the Blob does not exist.
  """
  def get!(id), do: Repo.get!(Blob, id)

  @doc """
  Creates a blob.
  """
  def create(attrs \\ %{}) do
    %Blob{}
    |> Blob.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a blob.
  """
  def update(%Blob{} = blob, attrs) do
    blob
    |> Blob.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a blob.
  """
  def delete(%Blob{} = blob) do
    Repo.delete(blob)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking blob changes.
  """
  def change(%Blob{} = blob, attrs \\ %{}) do
    Blob.changeset(blob, attrs)
  end
end
