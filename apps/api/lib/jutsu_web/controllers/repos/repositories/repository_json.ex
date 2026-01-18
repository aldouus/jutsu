defmodule JutsuWeb.RepositoryJSON do
  alias Jutsu.Repos.Repository

  @doc """
  Renders a list of repositories.
  """
  def index(%{repositories: repositories} = assigns) do
    %{data: for(repository <- repositories, do: data(repository))}
    |> maybe_cursor(assigns)
  end

  @doc """
  Renders a single repository.
  """
  def show(%{repository: repository}) do
    %{data: data(repository)}
  end

  defp data(%Repository{} = repository) do
    %{
      id: repository.id,
      name: repository.name,
      description: repository.description,
      url: repository.url,
      visibility: repository.visibility,
      stars_count: repository.stars_count
    }
  end

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end
end
