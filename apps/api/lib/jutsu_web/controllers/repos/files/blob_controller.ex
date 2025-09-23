defmodule JutsuWeb.BlobController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.Blob

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags(["blobs"])

  operation(:index,
    summary: "List blobs",
    responses: %{200 => Operation.response("Blobs", "application/json", %Schema{type: :object})}
  )

  def index(conn, _params) do
    blobs = Repos.list_blobs()
    render(conn, :index, blobs: blobs)
  end

  operation(:create,
    summary: "Create blob",
    request_body: Operation.request_body("Blob", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    blob_params = Map.get(params, "blob", params)

    with {:ok, %Blob{} = blob} <- Repos.create_blob(blob_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/blobs/#{blob}")
      |> render(:show, blob: blob)
    end
  end

  operation(:show,
    summary: "Get blob",
    parameters: [id: [in: :path, description: "Blob ID", type: :string, required: true]],
    responses: %{200 => Operation.response("Blob", "application/json", %Schema{type: :object})}
  )

  def show(conn, %{"id" => id}) do
    blob = Repos.get_blob!(id)
    render(conn, :show, blob: blob)
  end

  operation(:update,
    summary: "Update blob",
    parameters: [id: [in: :path, description: "Blob ID", type: :string, required: true]],
    request_body: Operation.request_body("Blob", "application/json", %Schema{type: :object}),
    responses: %{200 => Operation.response("Blob", "application/json", %Schema{type: :object})}
  )

  def update(conn, %{"id" => id} = params) do
    blob = Repos.get_blob!(id)
    blob_params = params |> Map.get("blob", params) |> Map.delete("id")

    with {:ok, %Blob{} = blob} <- Repos.update_blob(blob, blob_params) do
      render(conn, :show, blob: blob)
    end
  end

  operation(:delete,
    summary: "Delete blob",
    parameters: [id: [in: :path, description: "Blob ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    blob = Repos.get_blob!(id)

    with {:ok, %Blob{}} <- Repos.delete_blob(blob) do
      send_resp(conn, :no_content, "")
    end
  end
end
