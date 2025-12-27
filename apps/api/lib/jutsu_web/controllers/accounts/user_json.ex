defmodule JutsuWeb.UserJSON do
  alias Jutsu.Accounts.User

  @doc """
  Renders a list of users.
  """
  def index(%{users: users} = _assigns) do
    for(user <- users, do: data(user))
  end

  @doc """
  Renders a single user.
  """
  def show(%{user: user}) do
    data(user)
  end

  @doc """
  Renders a public user profile (without sensitive fields like email).
  """
  def show_public(%{user: user}) do
    public_data(user)
  end

  defp data(%User{} = user) do
    base = %{
      id: user.id,
      first_name: user.first_name,
      last_name: user.last_name,
      username: user.username,
      email: user.email,
      inserted_at: user.inserted_at,
      updated_at: user.updated_at
    }

    case User.avatar_urls(user) do
      nil -> base
      urls -> Map.put(base, :avatar_urls, urls)
    end
  end

  defp public_data(%User{} = user) do
    base = %{
      id: user.id,
      first_name: user.first_name,
      last_name: user.last_name,
      username: user.username,
      inserted_at: user.inserted_at,
      updated_at: user.updated_at
    }

    case User.avatar_urls(user) do
      nil -> base
      urls -> Map.put(base, :avatar_urls, urls)
    end
  end
end
