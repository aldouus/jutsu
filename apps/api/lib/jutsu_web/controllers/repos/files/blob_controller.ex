defmodule JutsuWeb.BlobController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.Files.BlobSchema
  alias Jutsu.Repos.Blobs
  alias Jutsu.Repos.Blob

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags ["blobs"]

  operation :content,
    operation_id: "get_blob_content",
    summary: "Get blob content",
    parameters: [
      id: [in: :path, description: "Blob ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Raw blob content",
        content: %{"text/plain" => [schema: %{type: :string}]}
      ],
      not_found: [description: "Not Found"]
    ]

  def content(conn, %{"id" => id} = params) do
    max_bytes = parse_max_bytes(Map.get(params, "max_bytes"))
    offset = parse_offset(Map.get(params, "offset"))

    JutsuWeb.Plugs.Authorize.with_repo_from(conn, :read_repository, {:blob, id}, fn conn, _repo ->
      result =
        if max_bytes do
          get_content_truncated(id, max_bytes, offset)
        else
          case Blobs.get_content(id) do
            {:ok, content} -> {:ok, content, nil, false}
            error -> error
          end
        end

      case result do
        {:ok, content, file_size, truncated} ->
          conn = put_resp_content_type(conn, "text/plain")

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

        {:error, :not_found} ->
          conn
          |> put_status(:not_found)
          |> json(%{error: "Blob not found"})

        {:error, :repository_not_found} ->
          conn
          |> put_status(:not_found)
          |> json(%{error: "Repository not found for blob"})

        {:error, {:blob_not_found, _}} ->
          conn
          |> put_status(:not_found)
          |> json(%{error: "Blob content not found in repository"})

        {:error, _reason} ->
          conn
          |> put_status(:internal_server_error)
          |> json(%{error: "Failed to fetch blob content"})
      end
    end)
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

  defp get_content_truncated(blob_id, max_bytes, offset) do
    alias Jutsu.Git.Storage

    with {:ok, blob} <- fetch_blob(blob_id),
         {:ok, repo_url} <- find_repo_url_for_blob(blob_id),
         {:ok, file_size} <- Storage.get_blob_size(repo_url, blob.sha) do
      if offset > 0 do
        remaining = file_size - offset
        read_bytes = min(max_bytes, max(remaining, 0))
        truncated = offset + read_bytes < file_size

        case Storage.get_blob_content_range(repo_url, blob.sha, offset, read_bytes) do
          {:ok, content} -> {:ok, content, file_size, truncated}
          error -> error
        end
      else
        if file_size <= max_bytes do
          case Storage.get_blob_content(repo_url, blob.sha) do
            {:ok, content} -> {:ok, content, file_size, false}
            error -> error
          end
        else
          case Storage.get_blob_content_truncated(repo_url, blob.sha, max_bytes) do
            {:ok, content} -> {:ok, content, file_size, true}
            error -> error
          end
        end
      end
    end
  end

  defp fetch_blob(blob_id) do
    case Blobs.get(blob_id) do
      nil -> {:error, :not_found}
      blob -> {:ok, blob}
    end
  end

  defp find_repo_url_for_blob(blob_id) do
    import Ecto.Query, warn: false
    alias Jutsu.Repos.{CommitFile, Commit, Repository}

    query =
      from cf in CommitFile,
        join: c in Commit,
        on: cf.commit_id == c.id,
        join: r in Repository,
        on: c.repository_id == r.id,
        where: cf.blob_id == ^blob_id or cf.old_blob_id == ^blob_id,
        select: r.url,
        limit: 1

    case Jutsu.Repo.one(query) do
      nil -> {:error, :repository_not_found}
      url -> {:ok, url}
    end
  end

  operation :index,
    operation_id: "list_blobs",
    summary: "List blobs",
    responses: [
      ok: [
        description: "Blobs",
        content: %{
          "application/json" => [schema: %{type: :array, items: BlobSchema.json_schema()}]
        }
      ]
    ]

  def index(conn, _params) do
    blobs = Blobs.list()
    render(conn, :index, blobs: blobs)
  end

  operation :create,
    operation_id: "create_blob",
    summary: "Create blob",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              r2_key: %{type: :string},
              size: %{type: :number},
              sha: %{type: :string}
            },
            required: [:r2_key, :size, :sha]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: BlobSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    blob_params = Map.get(params, "blob", params)

    with {:ok, %Blob{} = blob} <- Blobs.create(blob_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/blobs/#{blob}")
      |> render(:show, blob: blob)
    end
  end

  operation :show,
    operation_id: "get_blob",
    summary: "Get blob",
    parameters: [
      id: [in: :path, description: "Blob ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Blob",
        content: %{"application/json" => [schema: BlobSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    blob = Blobs.get!(id)
    render(conn, :show, blob: blob)
  end

  operation :update,
    operation_id: "update_blob",
    summary: "Update blob",
    parameters: [
      id: [in: :path, description: "Blob ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              r2_key: %{type: :string},
              size: %{type: :number},
              sha: %{type: :string}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Blob",
        content: %{"application/json" => [schema: BlobSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    blob = Blobs.get!(id)
    blob_params = params |> Map.get("blob", params) |> Map.delete("id")

    with {:ok, %Blob{} = blob} <- Blobs.update(blob, blob_params) do
      render(conn, :show, blob: blob)
    end
  end

  operation :delete,
    operation_id: "delete_blob",
    summary: "Delete blob",
    parameters: [
      id: [in: :path, description: "Blob ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    blob = Blobs.get!(id)

    with {:ok, %Blob{}} <- Blobs.delete(blob) do
      send_resp(conn, :no_content, "")
    end
  end
end
