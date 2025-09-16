defmodule JutsuWeb.BlobController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.Blob

  action_fallback JutsuWeb.FallbackController

  def index(conn, _params) do
    blobs = Repos.list_blobs()
    render(conn, :index, blobs: blobs)
  end

  def create(conn, params) do
    blob_params = Map.get(params, "blob", params)

    with {:ok, %Blob{} = blob} <- Repos.create_blob(blob_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/blobs/#{blob}")
      |> render(:show, blob: blob)
    end
  end

  def show(conn, %{"id" => id}) do
    blob = Repos.get_blob!(id)
    render(conn, :show, blob: blob)
  end

  def update(conn, %{"id" => id} = params) do
    blob = Repos.get_blob!(id)
    blob_params = params |> Map.get("blob", params) |> Map.delete("id")

    with {:ok, %Blob{} = blob} <- Repos.update_blob(blob, blob_params) do
      render(conn, :show, blob: blob)
    end
  end

  def delete(conn, %{"id" => id}) do
    blob = Repos.get_blob!(id)

    with {:ok, %Blob{}} <- Repos.delete_blob(blob) do
      send_resp(conn, :no_content, "")
    end
  end
end
