defmodule JutsuWeb.UserController do
  use JutsuWeb, :controller

  alias Jutsu.Accounts
  alias Jutsu.Accounts.User
  alias JutsuWeb.Schemas.Accounts.UserSchema
  alias JutsuWeb.Schemas.Accounts.PublicUserSchema

  action_fallback JutsuWeb.FallbackController
  plug :authorize_list_users when action in [:index]
  plug :authorize_create_user when action in [:create]
  plug :authorize_update_user when action in [:update]
  plug :authorize_delete_user when action in [:delete]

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

  defp authorize_update_user(conn, _opts),
    do:
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :update_user,
        policy: JutsuWeb.Policies.UserPolicy,
        load: :user_by_id_param
      )

  defp authorize_delete_user(conn, _opts),
    do:
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :delete_user,
        policy: JutsuWeb.Policies.UserPolicy,
        load: :user_by_id_param
      )

  tags ["users"]

  operation :index,
    operation_id: "list_users",
    summary: "List users",
    security: [%{"bearer" => []}],
    parameters: [
      limit: [
        in: :query,
        description: "Maximum number of results to return (default 50, max 100)",
        schema: %{type: :integer},
        required: false
      ],
      cursor: [
        in: :query,
        description: "Pagination cursor from a previous response's next_cursor",
        schema: %{type: :string},
        required: false
      ]
    ],
    responses: [
      ok: [
        description: "Users",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: %{
                  type: :array,
                  items: UserSchema.json_schema()
                },
                next_cursor: %{
                  type: [:string, :null]
                }
              },
              required: [:data, :next_cursor]
            }
          ]
        }
      ]
    ]

  def index(conn, params) do
    %{entries: users, next_cursor: next} = Accounts.list_users_paginated(params)
    render(conn, :index, users: users, next_cursor: next)
  end

  operation :create,
    operation_id: "create_user",
    summary: "Create user",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              first_name: %{type: :string},
              last_name: %{type: :string},
              username: %{type: :string},
              email: %{type: :string, format: :email},
              password: %{type: :string, minLength: 8}
            },
            required: [:first_name, :last_name, :username, :email, :password]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: UserSchema.json_schema()
              },
              required: [:data]
            }
          ]
        }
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

  operation :show_public_by_id,
    operation_id: "get_user_public",
    summary: "Get public user profile by ID",
    parameters: [
      id: [in: :path, description: "User ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Public user profile",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: PublicUserSchema.json_schema()
              },
              required: [:data]
            }
          ]
        }
      ],
      not_found: [
        description: "User not found"
      ]
    ]

  def show_public_by_id(conn, %{"id" => id}) do
    case Accounts.get_user(id) do
      nil -> {:error, :not_found}
      user -> render(conn, :show_public, user: user)
    end
  end

  operation :show_by_username,
    operation_id: "get_user_by_username",
    summary: "Get public user profile by username",
    parameters: [
      username: [in: :path, description: "Username", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Public user profile",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: PublicUserSchema.json_schema()
              },
              required: [:data]
            }
          ]
        }
      ],
      not_found: [
        description: "User not found"
      ]
    ]

  def show_by_username(conn, %{"username" => username}) do
    case Accounts.get_user_by_username(username) do
      nil -> {:error, :not_found}
      user -> render(conn, :show_public, user: user)
    end
  end

  operation :update,
    operation_id: "update_user",
    summary: "Update user",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "User ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              first_name: %{type: :string},
              last_name: %{type: :string},
              username: %{type: :string},
              email: %{type: :string, format: :email},
              password: %{type: :string, minLength: 8}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "User",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: UserSchema.json_schema()
              },
              required: [:data]
            }
          ]
        }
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
    operation_id: "delete_user",
    summary: "Delete user",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "User ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [
        description: "No Content"
      ]
    ]

  def delete(conn, %{"id" => id}) do
    user = Accounts.get_user!(id)

    with {:ok, %User{}} <- Accounts.delete_user(user) do
      send_resp(conn, :no_content, "")
    end
  end
end
