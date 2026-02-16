defmodule JutsuWeb.UserJSON do
  alias Jutsu.Accounts.User

  @doc """
  Renders a list of users.
  """
  def index(%{users: users} = assigns) do
    %{data: for(user <- users, do: data(user))}
    |> maybe_cursor(assigns)
  end

  @doc """
  Renders a single user.
  """
  def show(%{user: user}) do
    %{data: data(user)}
  end

  @doc """
  Renders a public user profile (without sensitive fields like email).
  """
  def show_public(%{user: user}) do
    %{data: public_data(user)}
  end

  defp data(%User{} = user) do
    %{
      id: user.id,
      first_name: user.first_name,
      last_name: user.last_name,
      username: user.username,
      email: user.email,
      totp_enabled: user.totp_enabled || false,
      inserted_at: user.inserted_at,
      updated_at: user.updated_at
    }
  end

  defp public_data(%User{} = user) do
    %{
      id: user.id,
      first_name: user.first_name,
      last_name: user.last_name,
      username: user.username,
      avatar_urls: User.avatar_urls(user),
      inserted_at: user.inserted_at,
      updated_at: user.updated_at
    }
  end

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end
end
