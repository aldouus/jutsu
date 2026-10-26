defmodule Jutsu.Repos.Blobs do
  @moduledoc """
  Context for managing blobs (binary large objects).
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{Blob, CommitFile, Commit, Repository}
  alias Jutsu.Git.Storage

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
  Gets a blob by ID, returns nil if not found.
  """
  def get(id), do: Repo.get(Blob, id)

  @doc """
  Gets the content of a blob by reading it from the git repository.
  Returns {:ok, content} or {:error, reason}.
  """
  def get_content(blob_id) do
    with {:ok, blob} <- fetch_blob(blob_id),
         {:ok, repo_url} <- find_repo_url_for_blob(blob_id),
         {:ok, content} <- Storage.get_blob_content(repo_url, blob.sha) do
      {:ok, content}
    end
  end

  defp fetch_blob(blob_id) do
    case get(blob_id) do
      nil -> {:error, :not_found}
      blob -> {:ok, blob}
    end
  end

  defp find_repo_url_for_blob(blob_id) do
    query =
      from cf in CommitFile,
        join: c in Commit,
        on: cf.commit_id == c.id,
        join: r in Repository,
        on: c.repository_id == r.id,
        where: cf.blob_id == ^blob_id or cf.old_blob_id == ^blob_id,
        select: r.url,
        limit: 1

    case Repo.one(query) do
      nil -> {:error, :repository_not_found}
      url -> {:ok, url}
    end
  end

  def repository_id_for_blob(blob_id) do
    query =
      from cf in CommitFile,
        join: c in Commit,
        on: cf.commit_id == c.id,
        where: cf.blob_id == ^blob_id or cf.old_blob_id == ^blob_id,
        select: c.repository_id,
        limit: 1

    Repo.one(query)
  end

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
