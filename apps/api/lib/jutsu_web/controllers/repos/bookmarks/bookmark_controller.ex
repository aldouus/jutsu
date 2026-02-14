defmodule JutsuWeb.BookmarkController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.Bookmarks.BookmarkSchema
  alias Jutsu.Repos.Bookmarks
  alias Jutsu.Repos.Bookmark
  alias JutsuWeb.Plugs.Authorize

  action_fallback JutsuWeb.FallbackController

  tags ["bookmarks"]

  operation :index,
    operation_id: "list_bookmarks",
    summary: "List bookmarks",
    description: "List bookmarks (JJ terminology for git branches) for a repository",
    parameters: [
      repository_id: [
        in: :query,
        description: "Repository ID",
        schema: %{type: :string},
        required: true
      ],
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
        description: "Bookmarks",
        content: %{
          "application/json" => [schema: %{type: :array, items: BookmarkSchema.json_schema()}]
        }
      ],
      bad_request: [
        description: "Bad Request",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def index(conn, params) do
    with repo_id when is_binary(repo_id) <- Map.get(params, "repository_id") do
      conn =
        Authorize.authorize_repo(
          conn,
          :read_repository,
          repo_id
        )

      if conn.halted do
        conn
      else
        current_user = conn.assigns[:current_user]

        %{entries: bookmarks, next_cursor: next} =
          Bookmarks.list_visible_to_user(current_user, repo_id, params)

        render(conn, :index, bookmarks: bookmarks, next_cursor: next)
      end
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation :create,
    operation_id: "create_bookmark",
    summary: "Create bookmark",
    description: "Create a bookmark (JJ terminology for git branch)",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              repository_id: %{type: :string, format: :uuid},
              name: %{type: :string},
              head_commit_id: %{type: :string, format: :uuid}
            },
            required: [:repository_id, :name]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: BookmarkSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    bookmark_params = Map.get(params, "bookmark", params)

    case Map.get(bookmark_params, "repository_id") || Map.get(bookmark_params, :repository_id) do
      repo_id when is_binary(repo_id) ->
        conn =
          Authorize.authorize_repo(
            conn,
            :write_repository,
            repo_id
          )

        conn

      _ ->
        :ok
    end

    with {:ok, %Bookmark{} = bookmark} <- Bookmarks.create(bookmark_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/bookmarks/#{bookmark}")
      |> render(:show, bookmark: bookmark)
    end
  end

  operation :show,
    operation_id: "get_bookmark",
    summary: "Get bookmark",
    parameters: [
      id: [in: :path, description: "Bookmark ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Bookmark",
        content: %{"application/json" => [schema: BookmarkSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    bookmark = Bookmarks.get!(id)

    conn =
      if bookmark.repository_id do
        Authorize.authorize_repo(conn, :read_repository, bookmark.repository_id)
      else
        conn
      end

    render(conn, :show, bookmark: bookmark)
  end

  operation :update,
    operation_id: "update_bookmark",
    summary: "Update bookmark",
    parameters: [
      id: [in: :path, description: "Bookmark ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              head_commit_id: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Bookmark",
        content: %{"application/json" => [schema: BookmarkSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    bookmark = Bookmarks.get!(id)

    conn =
      if bookmark.repository_id do
        Authorize.authorize_repo(conn, :write_repository, bookmark.repository_id)
      else
        conn
      end

    bookmark_params = params |> Map.get("bookmark", params) |> Map.delete("id")

    with {:ok, %Bookmark{} = bookmark} <- Bookmarks.update(bookmark, bookmark_params) do
      render(conn, :show, bookmark: bookmark)
    end
  end

  operation :delete,
    operation_id: "delete_bookmark",
    summary: "Delete bookmark",
    parameters: [
      id: [in: :path, description: "Bookmark ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    bookmark = Bookmarks.get!(id)

    conn =
      if bookmark.repository_id do
        Authorize.authorize_repo(conn, :write_repository, bookmark.repository_id)
      else
        conn
      end

    with {:ok, %Bookmark{}} <- Bookmarks.delete(bookmark) do
      send_resp(conn, :no_content, "")
    end
  end
end
