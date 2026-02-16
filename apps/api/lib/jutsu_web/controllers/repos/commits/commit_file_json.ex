defmodule JutsuWeb.CommitFileJSON do
  alias Jutsu.Repos.CommitFile

  @doc """
  Renders a list of commit_files.
  """
  def index(%{commit_files: commit_files}) do
    for(commit_file <- commit_files, do: data(commit_file))
  end

  @doc """
  Renders a single commit_file.
  """
  def show(%{commit_file: commit_file}) do
    data(commit_file)
  end

  defp data(%CommitFile{} = commit_file) do
    base = %{
      id: commit_file.id,
      commit_id: commit_file.commit_id,
      file_id: commit_file.file_id,
      blob_id: commit_file.blob_id,
      old_blob_id: commit_file.old_blob_id,
      change_type: commit_file.change_type,
      lines_added: commit_file.lines_added,
      lines_deleted: commit_file.lines_deleted,
      inserted_at: commit_file.inserted_at,
      updated_at: commit_file.updated_at
    }

    if Ecto.assoc_loaded?(commit_file.file) and commit_file.file do
      Map.put(base, :path, commit_file.file.path)
    else
      base
    end
  end
end
