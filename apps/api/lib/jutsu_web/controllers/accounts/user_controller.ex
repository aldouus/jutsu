defmodule JutsuWeb.UserController do
  use JutsuWeb, :controller

  alias Jutsu.Accounts
  alias Jutsu.Accounts.User

  action_fallback JutsuWeb.FallbackController

  def index(conn, params) do
    %{entries: users, next_cursor: next} = Accounts.list_users_paginated(params)
    render(conn, :index, users: users, next_cursor: next)
  end

  def create(conn, params) do
    user_params = Map.get(params, "user", params)

    with {:ok, %User{} = user} <- Accounts.create_user(user_params) do
      conn
      |> put_status(:created)
      |> render(:show, user: user)
    end
  end

  def show(conn, %{"id" => id}) do
    user = Accounts.get_user!(id)
    render(conn, :show, user: user)
  end

  def update(conn, %{"id" => id} = params) do
    user = Accounts.get_user!(id)
    user_params = params |> Map.get("user", params) |> Map.delete("id")

    with {:ok, %User{} = user} <- Accounts.update_user(user, user_params) do
      render(conn, :show, user: user)
    end
  end

  def delete(conn, %{"id" => id}) do
    user = Accounts.get_user!(id)

    with {:ok, %User{}} <- Accounts.delete_user(user) do
      send_resp(conn, :no_content, "")
    end
  end
end
