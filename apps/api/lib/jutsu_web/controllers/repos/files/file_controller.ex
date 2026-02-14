defmodule JutsuWeb.FileController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.Files.FileSchema
  alias Jutsu.Repos.Files
  alias Jutsu.Repos.File

  action_fallback JutsuWeb.FallbackController

  tags ["files"]

  operation :content,
    operation_id: "get_file_content",
    summary: "Get file content at a bookmark",
    parameters: [
      repository_id: [in: :query, description: "Repository ID", schema: %{type: :string}, required: true],
      bookmark_id: [in: :query, description: "Bookmark ID", schema: %{type: :string}, required: true],
      path: [in: :query, description: "File path", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "File content",
        content: %{
          "text/plain" => [schema: %{type: :string}]
        }
      ],
      not_found: [
        description: "Not Found",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def content(conn, params) do
    repo_id = Map.get(params, "repository_id")
    bookmark_id = Map.get(params, "bookmark_id")
    path = Map.get(params, "path")

    if is_binary(repo_id) and is_binary(bookmark_id) and is_binary(path) do
      conn =
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :read_repository,
          repo_id
        )

      case Files.get_content_at_bookmark(repo_id, bookmark_id, path) do
        {:ok, content} ->
          conn
          |> put_resp_content_type("text/plain")
          |> send_resp(200, content)

        {:error, :repository_not_found} ->
          conn |> put_status(:not_found) |> json(%{error: "Repository not found"})

        {:error, :bookmark_not_found} ->
          conn |> put_status(:not_found) |> json(%{error: "Bookmark not found"})

        {:error, :commit_not_found} ->
          conn |> put_status(:not_found) |> json(%{error: "Commit not found"})

        {:error, :no_head_commit} ->
          conn |> put_status(:not_found) |> json(%{error: "Bookmark has no head commit"})

        {:error, :file_not_found} ->
          conn |> put_status(:not_found) |> json(%{error: "File not found"})

        {:error, _} ->
          conn |> put_status(:not_found) |> json(%{error: "Failed to get file content"})
      end
    else
      conn |> put_status(:bad_request) |> json(%{error: "repository_id, bookmark_id, and path are required"})
    end
  end

  operation :index,
    operation_id: "list_files",
    summary: "List files",
    parameters: [
      repository_id: [in: :query, description: "Repository ID", schema: %{type: :string}, required: true],
      bookmark_id: [in: :query, description: "Filter to files at this bookmark's head commit", schema: %{type: :string}, required: false],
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
        description: "Files",
        content: %{
          "application/json" => [schema: %{type: :array, items: FileSchema.json_schema()}]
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
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :read_repository,
          repo_id
        )

      current_user = conn.assigns[:current_user]

      %{entries: files, blob_map: blob_map, next_cursor: next} =
        Files.list_visible_to_user(current_user, repo_id, params)

      render(conn, :index, files: files, blob_map: blob_map, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation :create,
    operation_id: "create_file",
    summary: "Create file",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              repository_id: %{type: :string, format: :uuid},
              path: %{type: :string}
            },
            required: [:repository_id, :path]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: FileSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    file_params = Map.get(params, "file", params)

    case Map.get(file_params, "repository_id") || Map.get(file_params, :repository_id) do
      repo_id when is_binary(repo_id) ->
        conn =
          JutsuWeb.Plugs.Authorize.authorize_repo(
            conn,
            :write_repository,
            repo_id
          )

        conn

      _ ->
        :ok
    end

    with {:ok, %File{} = file} <- Files.create(file_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/files/#{file}")
      |> render(:show, file: file)
    end
  end

  operation :show,
    operation_id: "get_file",
    summary: "Get file",
    parameters: [
      id: [in: :path, description: "File ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "File",
        content: %{"application/json" => [schema: FileSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    file = Files.get!(id)

    conn =
      if file.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :read_repository, file.repository_id)
      else
        conn
      end

    render(conn, :show, file: file)
  end

  operation :update,
    operation_id: "update_file",
    summary: "Update file",
    parameters: [
      id: [in: :path, description: "File ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              path: %{type: :string}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "File",
        content: %{"application/json" => [schema: FileSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    file = Files.get!(id)

    conn =
      if file.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, file.repository_id)
      else
        conn
      end

    file_params = params |> Map.get("file", params) |> Map.delete("id")

    with {:ok, %File{} = file} <- Files.update(file, file_params) do
      render(conn, :show, file: file)
    end
  end

  operation :delete,
    operation_id: "delete_file",
    summary: "Delete file",
    parameters: [
      id: [in: :path, description: "File ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    file = Files.get!(id)

    conn =
      if file.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, file.repository_id)
      else
        conn
      end

    with {:ok, %File{}} <- Files.delete(file) do
      send_resp(conn, :no_content, "")
    end
  end
end
