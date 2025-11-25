defmodule JutsuWeb.BlobController do
  use JutsuWeb, :controller

  alias Jutsu.Repos.Blobs
  alias Jutsu.Repos.Blob

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags ["blobs"]

  operation :index,
    summary: "List blobs",
    responses: [
      ok: [
        description: "Blobs",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def index(conn, _params) do
    blobs = Blobs.list()
    render(conn, :index, blobs: blobs)
  end

  operation :create,
    summary: "Create blob",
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
    blob_params = Map.get(params, "blob", params)

    with {:ok, %Blob{} = blob} <- Blobs.create(blob_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/blobs/#{blob}")
      |> render(:show, blob: blob)
    end
  end

  operation :show,
    summary: "Get blob",
    parameters: [
      id: [in: :path, description: "Blob ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Blob",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    blob = Blobs.get!(id)
    render(conn, :show, blob: blob)
  end

  operation :update,
    summary: "Update blob",
    parameters: [
      id: [in: :path, description: "Blob ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{"application/json" => [schema: %{type: :object}]}
    ],
    responses: [
      ok: [
        description: "Blob",
        content: %{"application/json" => [schema: %{type: :object}]}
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
