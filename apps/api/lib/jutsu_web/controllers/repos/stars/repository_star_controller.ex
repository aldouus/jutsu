defmodule JutsuWeb.RepositoryStarController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.RepositoryStar
  alias JutsuWeb.Schemas.Repos.Stars.RepositoryStarSchema
  alias JutsuWeb.Plugs.Authorize

  action_fallback JutsuWeb.FallbackController

  tags ["repository_stars"]

  operation :index,
    operation_id: "list_repository_stars",
    summary: "List repository stars",
    security: [%{"bearer" => []}],
    parameters: [
      repository_id: [
        in: :query,
        description: "Repository ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ],
      limit: [
        in: :query,
        description: "Number of items to return",
        schema: %{type: :integer},
        required: false
      ],
      cursor: [
        in: :query,
        description: "Cursor for pagination",
        schema: %{type: :string},
        required: false
      ]
    ],
    responses: [
      ok: [
        description: "Repository stars",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: %{type: :array, items: RepositoryStarSchema.json_schema()},
                next_cursor: %{type: [:string, :null]}
              },
              required: [:data]
            }
          ]
        }
      ],
      bad_request: [
        description: "Bad request",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                error: %{type: :string}
              }
            }
          ]
        }
      ]
    ]

  def index(conn, params) do
    with repo_id when is_binary(repo_id) <- Map.get(params, "repository_id") do
      Authorize.authorize_repo(conn, :read_repository, repo_id)

      %{entries: repository_stars, next_cursor: next} =
        Repos.list_repository_stars_by_repository_paginated(repo_id, params)

      render(conn, :index, repository_stars: repository_stars, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation :create,
    operation_id: "star_repository",
    summary: "Star a repository",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              repository_id: %{type: :string, format: :uuid}
            },
            required: [:repository_id]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: RepositoryStarSchema.json_schema()]}
      ],
      conflict: [
        description: "Already starred",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                error: %{type: :string}
              }
            }
          ]
        }
      ]
    ]

  def create(conn, %{"repository_id" => repo_id}) do
    current_user = conn.assigns[:current_user]

    Authorize.authorize_repo(conn, :read_repository, repo_id)

    params = %{"repository_id" => repo_id, "user_id" => current_user.id}

    case Repos.create_repository_star(params) do
      {:ok, %RepositoryStar{} = repository_star} ->
        conn
        |> put_status(:created)
        |> put_resp_header("location", ~p"/api/repository_stars/#{repository_star}")
        |> render(:show, repository_star: repository_star)

      {:error, %Ecto.Changeset{errors: errors}} ->
        if Keyword.has_key?(errors, :repository_id) do
          conn
          |> put_status(:conflict)
          |> json(%{error: "already starred"})
        else
          {:error, Ecto.Changeset.change(%RepositoryStar{}, errors)}
        end
    end
  end

  operation :show,
    operation_id: "get_repository_star",
    summary: "Get repository star",
    security: [%{"bearer" => []}],
    parameters: [
      id: [
        in: :path,
        description: "Star ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ]
    ],
    responses: [
      ok: [
        description: "Repository star",
        content: %{"application/json" => [schema: RepositoryStarSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    repository_star = Repos.get_repository_star!(id)

    Authorize.authorize_repo(conn, :read_repository, repository_star.repository_id)

    render(conn, :show, repository_star: repository_star)
  end

  operation :delete,
    operation_id: "unstar_repository",
    summary: "Unstar a repository",
    security: [%{"bearer" => []}],
    parameters: [
      id: [
        in: :path,
        description: "Star ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ]
    ],
    responses: [
      no_content: [description: "No Content"],
      forbidden: [
        description: "Forbidden",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                error: %{type: :string}
              }
            }
          ]
        }
      ]
    ]

  def delete(conn, %{"id" => id}) do
    current_user = conn.assigns[:current_user]
    repository_star = Repos.get_repository_star!(id)

    if repository_star.user_id != current_user.id do
      conn
      |> put_status(:forbidden)
      |> json(%{error: "forbidden"})
      |> halt()
    else
      with {:ok, %RepositoryStar{}} <- Repos.delete_repository_star(repository_star) do
        send_resp(conn, :no_content, "")
      end
    end
  end

  operation :my_stars,
    operation_id: "list_my_starred_repositories",
    summary: "List repositories starred by the current user",
    security: [%{"bearer" => []}],
    parameters: [
      limit: [
        in: :query,
        description: "Number of items to return",
        schema: %{type: :integer},
        required: false
      ],
      cursor: [
        in: :query,
        description: "Cursor for pagination",
        schema: %{type: :string},
        required: false
      ]
    ],
    responses: [
      ok: [
        description: "Starred repositories",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: %{type: :array, items: RepositoryStarSchema.json_schema()},
                next_cursor: %{type: [:string, :null]}
              },
              required: [:data]
            }
          ]
        }
      ]
    ]

  def my_stars(conn, params) do
    current_user = conn.assigns[:current_user]

    %{entries: repository_stars, next_cursor: next} =
      Repos.list_starred_repositories_by_user_paginated(current_user.id, params)

    render(conn, :index, repository_stars: repository_stars, next_cursor: next)
  end

  operation :unstar_by_repo,
    operation_id: "unstar_repository_by_repo_id",
    summary: "Unstar a repository by repository ID",
    security: [%{"bearer" => []}],
    parameters: [
      repository_id: [
        in: :path,
        description: "Repository ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ]
    ],
    responses: [
      no_content: [description: "No Content"],
      not_found: [
        description: "Not found (not starred)",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                error: %{type: :string}
              }
            }
          ]
        }
      ]
    ]

  def unstar_by_repo(conn, %{"repository_id" => repository_id}) do
    current_user = conn.assigns[:current_user]

    case Repos.get_repository_star_by_user_and_repo(current_user.id, repository_id) do
      nil ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "not starred"})

      repository_star ->
        with {:ok, %RepositoryStar{}} <- Repos.delete_repository_star(repository_star) do
          send_resp(conn, :no_content, "")
        end
    end
  end
end
