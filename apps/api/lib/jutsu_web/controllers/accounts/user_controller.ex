defmodule JutsuWeb.UserController do
  use JutsuWeb, :controller

  alias Jutsu.Accounts
  alias Jutsu.Accounts.User

  action_fallback JutsuWeb.FallbackController
  plug :authorize_list_users when action in [:index]
  plug :authorize_create_user when action in [:create]
  plug :authorize_read_user when action in [:show]
  plug :authorize_update_user when action in [:update]

  defp authorize_list_users(conn, _opts),
    do:
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :list_users,
        policy: JutsuWeb.Policies.UserPolicy
      )

  defp authorize_create_user(conn, _opts),
    do:
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :create_user,
        policy: JutsuWeb.Policies.UserPolicy
      )

  defp authorize_read_user(conn, _opts),
    do:
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :read_user,
        policy: JutsuWeb.Policies.UserPolicy,
        load: :user_by_id_param
      )

  defp authorize_update_user(conn, _opts),
    do:
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :update_user,
        policy: JutsuWeb.Policies.UserPolicy,
        load: :user_by_id_param
      )

  tags ["users"]

  operation :index,
    summary: "List users",
    security: [%{"bearer" => []}],
    responses: [
      ok: [
        description: "Users",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def index(conn, params) do
    %{entries: users, next_cursor: next} = Accounts.list_users_paginated(params)
    render(conn, :index, users: users, next_cursor: next)
  end

  operation :create,
    summary: "Create user",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{"application/json" => [schema: %{type: :object}]}
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def create(conn, params) do
    user_params = Map.get(params, "user", params)

    with {:ok, %User{} = user} <- Accounts.create_user(user_params) do
      conn
      |> put_status(:created)
      |> render(:show, user: user)
    end
  end

  operation :show,
    summary: "Get user",
    security: [%{"bearer" => []}],
    parameters: [id: [in: :path, description: "User ID", schema: %{type: :string}, required: true]],
    responses: [
      ok: [
        description: "User",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    user = Accounts.get_user!(id)
    render(conn, :show, user: user)
  end

  operation :update,
    summary: "Update user",
    security: [%{"bearer" => []}],
    parameters: [id: [in: :path, description: "User ID", schema: %{type: :string}, required: true]],
    request_body: [
      required: true,
      content: %{"application/json" => [schema: %{type: :object}]}
    ],
    responses: [
      ok: [
        description: "User",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    user = Accounts.get_user!(id)
    user_params = params |> Map.get("user", params) |> Map.delete("id")

    with {:ok, %User{} = user} <- Accounts.update_user(user, user_params) do
      render(conn, :show, user: user)
    end
  end

  operation :delete,
    summary: "Delete user",
    security: [%{"bearer" => []}],
    parameters: [id: [in: :path, description: "User ID", schema: %{type: :string}, required: true]],
    responses: [
      no_content: [
        description: "No Content",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def delete(conn, %{"id" => id}) do
    user = Accounts.get_user!(id)

    with {:ok, %User{}} <- Accounts.delete_user(user) do
      send_resp(conn, :no_content, "")
    end
  end
end
