defmodule JutsuWeb.TeamJSON do
  alias Jutsu.Accounts.Team

  @doc """
  Renders a list of teams.
  """
  def index(%{teams: teams} = assigns) do
    %{data: for(team <- teams, do: data(team))}
    |> maybe_cursor(assigns)
  end

  @doc """
  Renders a single team.
  """
  def show(%{team: team}) do
    %{data: data(team)}
  end

  defp data(%Team{} = team) do
    base = %{
      id: team.id,
      name: team.name,
      slug: team.slug,
      email: team.email
    }

    case Team.avatar_urls(team) do
      nil -> base
      urls -> Map.put(base, :avatar_urls, urls)
    end
  end

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end
end
