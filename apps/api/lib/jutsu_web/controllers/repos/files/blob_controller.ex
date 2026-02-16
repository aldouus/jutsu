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

  def content(conn, %{"id" => id}) do
    case Blobs.get_content(id) do
      {:ok, content} ->
        conn
        |> put_resp_content_type("text/plain")
        |> send_resp(200, content)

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
