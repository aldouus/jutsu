defmodule JutsuWeb.RepositoryJSON do
  alias Jutsu.Repos.Repository

  @doc """
  Renders a list of repositories.
  """
  def index(%{repositories: repositories} = _assigns) do
    for(repository <- repositories, do: data(repository))
  end

  @doc """
  Renders a single repository.
  """
  def show(%{repository: repository}) do
    data(repository)
  end

  defp data(%Repository{} = repository) do
    %{
      id: repository.id,
      name: repository.name,
      description: repository.description,
      url: repository.url,
      visibility: repository.visibility
    }
  end

end
