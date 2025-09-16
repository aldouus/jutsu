defmodule JutsuWeb.RepositoryCollaboratorJSON do
  alias Jutsu.Repos.RepositoryCollaborator

  @doc """
  Renders a list of repository_collaborators.
  """
  def index(%{repository_collaborators: repository_collaborators}) do
    %{data: for(repository_collaborator <- repository_collaborators, do: data(repository_collaborator))}
  end

  @doc """
  Renders a single repository_collaborator.
  """
  def show(%{repository_collaborator: repository_collaborator}) do
    %{data: data(repository_collaborator)}
  end

  defp data(%RepositoryCollaborator{} = repository_collaborator) do
    %{
      id: repository_collaborator.id,
      subject_type: repository_collaborator.subject_type,
      subject_id: repository_collaborator.subject_id,
      granted_at: repository_collaborator.granted_at
    }
  end
end
