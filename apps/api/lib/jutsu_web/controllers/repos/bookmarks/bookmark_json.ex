defmodule JutsuWeb.BookmarkJSON do
  alias Jutsu.Repos.Bookmark

  @doc """
  Renders a list of bookmarks.
  """
  def index(%{bookmarks: bookmarks} = assigns) do
    %{data: for(bookmark <- bookmarks, do: data(bookmark))}
    |> maybe_cursor(assigns)
  end

  @doc """
  Renders a single bookmark.
  """
  def show(%{bookmark: bookmark}) do
    %{data: data(bookmark)}
  end

  defp data(%Bookmark{} = bookmark) do
    %{
      id: bookmark.id,
      name: bookmark.name,
      commit_count: bookmark.commit_count
    }
  end

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end
end
