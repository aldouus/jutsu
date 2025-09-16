defmodule JutsuWeb.FileController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.File

  action_fallback JutsuWeb.FallbackController

  def index(conn, params) do
    with repo_id when is_binary(repo_id) <- Map.get(params, "repository_id") do
      %{entries: files, next_cursor: next} =
        Repos.list_files_by_repository_paginated(repo_id, params)

      render(conn, :index, files: files, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  def create(conn, params) do
    file_params = Map.get(params, "file", params)

    with {:ok, %File{} = file} <- Repos.create_file(file_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/files/#{file}")
      |> render(:show, file: file)
    end
  end

  def show(conn, %{"id" => id}) do
    file = Repos.get_file!(id)
    render(conn, :show, file: file)
  end

  def update(conn, %{"id" => id} = params) do
    file = Repos.get_file!(id)
    file_params = params |> Map.get("file", params) |> Map.delete("id")

    with {:ok, %File{} = file} <- Repos.update_file(file, file_params) do
      render(conn, :show, file: file)
    end
  end

  def delete(conn, %{"id" => id}) do
    file = Repos.get_file!(id)

    with {:ok, %File{}} <- Repos.delete_file(file) do
      send_resp(conn, :no_content, "")
    end
  end
end
