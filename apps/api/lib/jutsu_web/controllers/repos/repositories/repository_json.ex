defmodule JutsuWeb.RepositoryJSON do
  alias Jutsu.Repos.Repository
  alias JutsuWeb.Helpers.ViewerPermissions

  @doc """
  Renders a list of repositories.
  """
  def index(%{repositories: repositories, current_user: current_user} = assigns) do
    %{data: for(repository <- repositories, do: data(repository, current_user))}
    |> maybe_cursor(assigns)
  end

  def index(%{repositories: repositories} = assigns) do
    %{data: for(repository <- repositories, do: data(repository, nil))}
    |> maybe_cursor(assigns)
  end

  @doc """
  Renders a single repository.
  """
  def show(%{repository: repository, current_user: current_user}) do
    %{data: data(repository, current_user)}
  end

  def show(%{repository: repository}) do
    %{data: data(repository, nil)}
  end

  defp data(%Repository{} = repository, current_user) do
    base = %{
      id: repository.id,
      name: repository.name,
      description: repository.description,
      url: repository.url,
      visibility: repository.visibility,
      stars_count: repository.stars_count,
      owner_user_id: repository.owner_user_id,
      owner_team_id: repository.owner_team_id,
      imported_from_url: repository.imported_from_url,
      import_status: repository.import_status,
      inserted_at: repository.inserted_at,
      updated_at: repository.updated_at
    }

    viewer_permissions = ViewerPermissions.for_repository(current_user, repository)
    Map.put(base, :viewer_permissions, viewer_permissions)
  end

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end
end
