defmodule JutsuWeb.RepositoryCollaboratorJSON do
  alias Jutsu.Repos.RepositoryCollaborator

  @doc """
  Renders a list of repository_collaborators.
  """
  def index(%{repository_collaborators: repository_collaborators} = assigns) do
    %{
      data:
        for(
          repository_collaborator <- repository_collaborators,
          do: data(repository_collaborator)
        )
    }
    |> maybe_cursor(assigns)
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
      repository_id: repository_collaborator.repository_id,
      role_id: repository_collaborator.role_id,
      subject_type: repository_collaborator.subject_type,
      subject_id: repository_collaborator.subject_id,
      granted_at: repository_collaborator.granted_at
    }
  end

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end

  defp maybe_cursor(payload, _), do: payload
end
