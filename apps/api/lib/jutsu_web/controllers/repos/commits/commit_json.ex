defmodule JutsuWeb.CommitJSON do
  alias Jutsu.Repos.Commit

  @doc """
  Renders a list of commits.
  """
  def index(%{commits: commits} = assigns) do
    %{data: for(commit <- commits, do: data(commit))}
    |> maybe_cursor(assigns)
  end

  @doc """
  Renders a single commit.
  """
  def show(%{commit: commit}) do
    %{data: data(commit)}
  end

  defp data(%Commit{} = commit) do
    %{
      id: commit.id,
      sha: commit.sha,
      change_id: commit.change_id,
      message: commit.message,
      committed_at: commit.committed_at,
      author: author_data(commit)
    }
  end

  defp author_data(%Commit{author: %{id: id, username: username, email: email} = user}) do
    %{
      id: id,
      username: username,
      email: email,
      avatar_urls: Jutsu.Accounts.User.avatar_urls(user),
      first_name: user.first_name,
      last_name: user.last_name
    }
  end

  defp author_data(%Commit{author_name: name, author_email: email})
       when not is_nil(name) or not is_nil(email) do
    %{
      name: name,
      email: email
    }
  end

  defp author_data(_), do: nil

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end
end
