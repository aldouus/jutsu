defmodule JutsuWeb.RepositoryStarJSON do
  alias Jutsu.Repos.RepositoryStar

  @doc """
  Renders a list of repository_stars.
  """
  def index(%{repository_stars: repository_stars} = assigns) do
    %{data: for(repository_star <- repository_stars, do: data(repository_star))}
    |> maybe_cursor(assigns)
  end

  @doc """
  Renders a single repository_star.
  """
  def show(%{repository_star: repository_star}) do
    %{data: data(repository_star)}
  end

  defp data(%RepositoryStar{} = repository_star) do
    %{
      id: repository_star.id,
      user_id: repository_star.user_id,
      repository_id: repository_star.repository_id,
      inserted_at: repository_star.inserted_at,
      updated_at: repository_star.updated_at
    }
  end

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end
end
