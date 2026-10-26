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
      repository_id: [
        in: :query,
        description: "Repository ID",
        schema: %{type: :string},
        required: true
      ],
      bookmark_id: [
        in: :query,
        description: "Bookmark ID",
        schema: %{type: :string},
        required: true
      ],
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
    max_bytes = parse_max_bytes(Map.get(params, "max_bytes"))
    offset = parse_offset(Map.get(params, "offset"))

    if is_binary(repo_id) and is_binary(bookmark_id) and is_binary(path) do
      JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, repo_id, fn conn, _repo ->
        bookmark = Jutsu.Repo.get(Jutsu.Repos.Bookmark, bookmark_id)

        cond do
          is_nil(bookmark) ->
            conn |> put_status(:not_found) |> json(%{error: "Bookmark not found"})

          bookmark.repository_id != repo_id ->
            conn |> put_status(:not_found) |> json(%{error: "not_found"})

          true ->
            result =
              if max_bytes do
                get_content_with_size(repo_id, bookmark_id, path, max_bytes, offset)
              else
                case Files.get_content_at_bookmark(repo_id, bookmark_id, path) do
                  {:ok, content} -> {:ok, content, nil, false}
                  error -> error
                end
              end

            case result do
              {:ok, content, file_size, truncated} ->
                conn = put_resp_content_type(conn, "text/plain")
                conn = put_resp_header(conn, "cache-control", "no-cache")

                conn =
                  if file_size,
                    do: put_resp_header(conn, "x-file-size", Integer.to_string(file_size)),
                    else: conn

                conn =
                  if truncated,
                    do: put_resp_header(conn, "x-content-truncated", "true"),
                    else: put_resp_header(conn, "x-content-truncated", "false")

                conn =
                  if offset > 0,
                    do: put_resp_header(conn, "x-content-offset", Integer.to_string(offset)),
                    else: conn

                send_resp(conn, 200, content)

              {:error, :repository_not_found} ->
                conn |> put_status(:not_found) |> json(%{error: "Repository not found"})

              {:error, :bookmark_not_found} ->
                conn |> put_status(:not_found) |> json(%{error: "Bookmark not found"})

              {:error, :file_not_found} ->
                conn |> put_status(:not_found) |> json(%{error: "File not found"})

              {:error, _} ->
                conn |> put_status(:not_found) |> json(%{error: "Failed to get file content"})
            end
        end
      end)
    else
      conn
      |> put_status(:bad_request)
      |> json(%{error: "repository_id, bookmark_id, and path are required"})
    end
  end

  defp parse_max_bytes(nil), do: nil

  defp parse_max_bytes(val) when is_binary(val) do
    case Integer.parse(val) do
      {n, ""} when n > 0 -> n
      _ -> nil
    end
  end

  defp parse_max_bytes(_), do: nil

  defp parse_offset(nil), do: 0

  defp parse_offset(val) when is_binary(val) do
    case Integer.parse(val) do
      {n, ""} when n > 0 -> n
      _ -> 0
    end
  end

  defp parse_offset(_), do: 0

  defp get_content_with_size(repo_id, bookmark_id, path, max_bytes, offset) do
    alias Jutsu.Repos.{Bookmark, Repository}
    alias Jutsu.Git.Storage

    with %Repository{} = repo <-
           Jutsu.Repo.get(Repository, repo_id) || {:error, :repository_not_found},
         %Bookmark{} = bookmark <-
           Jutsu.Repo.get(Bookmark, bookmark_id) || {:error, :bookmark_not_found},
         {:ok, file_size} <- Storage.get_file_size(repo.url, bookmark.name, path) do
      if offset > 0 do
        remaining = file_size - offset
        read_bytes = min(max_bytes, max(remaining, 0))
        truncated = offset + read_bytes < file_size

        case Storage.get_file_at_commit_range(repo.url, bookmark.name, path, offset, read_bytes) do
          {:ok, content} -> {:ok, content, file_size, truncated}
          error -> error
        end
      else
        if file_size <= max_bytes do
          case Storage.get_file_at_commit(repo.url, bookmark.name, path) do
            {:ok, content} -> {:ok, content, file_size, false}
            error -> error
          end
        else
          case Storage.get_file_at_commit_truncated(repo.url, bookmark.name, path, max_bytes) do
            {:ok, content} -> {:ok, content, file_size, true}
            error -> error
          end
        end
      end
    end
  end

  operation :tree,
    operation_id: "list_file_tree",
    summary: "List directory entries at a path",
    parameters: [
      repository_id: [
        in: :query,
        description: "Repository ID",
        schema: %{type: :string},
        required: true
      ],
      bookmark_id: [
        in: :query,
        description: "Bookmark ID",
        schema: %{type: :string},
        required: true
      ],
      path: [
        in: :query,
        description: "Directory path (empty for root)",
        schema: %{type: :string},
        required: false
      ]
    ],
    responses: [
      ok: [
        description: "Tree entries",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: %{
                  type: :array,
                  items: %{
                    type: :object,
                    properties: %{
                      name: %{type: :string},
                      path: %{type: :string},
                      type: %{type: :string, enum: ["blob", "tree"]}
                    }
                  }
                }
              }
            }
          ]
        }
      ]
    ]

  def tree(conn, params) do
    repo_id = Map.get(params, "repository_id")
    bookmark_id = Map.get(params, "bookmark_id")
    tree_path = Map.get(params, "path", "")

    if is_binary(repo_id) and is_binary(bookmark_id) do
      JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, repo_id, fn conn, repo ->
        alias Jutsu.Repos.Bookmark
        alias Jutsu.Git.Storage

        bookmark = Jutsu.Repo.get(Bookmark, bookmark_id)

        cond do
          is_nil(bookmark) or bookmark.repository_id != repo.id ->
            conn |> put_status(:not_found) |> json(%{error: "not_found"})

          true ->
            case Storage.list_tree_at_path(repo.url, bookmark.name, tree_path || "") do
              {:ok, entries} ->
                conn
                |> put_resp_header("cache-control", "no-cache")
                |> json(%{data: entries})

              {:error, _reason} ->
                json(conn, %{data: []})
            end
        end
      end)
    else
      conn
      |> put_status(:bad_request)
      |> json(%{error: "repository_id and bookmark_id are required"})
    end
  end

  operation :index,
    operation_id: "list_files",
    summary: "List files",
    parameters: [
      repository_id: [
        in: :query,
        description: "Repository ID",
        schema: %{type: :string},
        required: true
      ],
      bookmark_id: [
        in: :query,
        description: "Filter to files at this bookmark's head commit",
        schema: %{type: :string},
        required: false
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
    JutsuWeb.Plugs.Authorize.with_repo(
      conn,
      :read_repository,
      Map.get(params, "repository_id"),
      fn conn, repo ->
        current_user = conn.assigns[:current_user]

        %{entries: files, blob_map: blob_map, next_cursor: next} =
          Files.list_visible_to_user(current_user, repo.id, params)

        render(conn, :index, files: files, blob_map: blob_map, next_cursor: next)
      end
    )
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
    repo_id = Map.get(file_params, "repository_id") || Map.get(file_params, :repository_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, repo_id, fn conn, _repo ->
      with {:ok, %File{} = file} <- Files.create(file_params) do
        conn
        |> put_status(:created)
        |> put_resp_header("location", ~p"/api/files/#{file}")
        |> render(:show, file: file)
      end
    end)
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

    JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, file.repository_id, fn conn,
                                                                                      _repo ->
      render(conn, :show, file: file)
    end)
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

    JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, file.repository_id, fn conn,
                                                                                       _repo ->
      file_params = params |> Map.get("file", params) |> Map.delete("id")

      with {:ok, %File{} = file} <- Files.update(file, file_params) do
        render(conn, :show, file: file)
      end
    end)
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

    JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, file.repository_id, fn conn,
                                                                                       _repo ->
      with {:ok, %File{}} <- Files.delete(file) do
        send_resp(conn, :no_content, "")
      end
    end)
  end
end
