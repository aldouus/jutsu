defmodule JutsuWeb.CommitFileController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.CommitFile

  action_fallback JutsuWeb.FallbackController

  def index(conn, _params) do
    commit_files = Repos.list_commit_files()
    render(conn, :index, commit_files: commit_files)
  end

  def create(conn, params) do
    commit_file_params = Map.get(params, "commit_file", params)

    with {:ok, %CommitFile{} = commit_file} <- Repos.create_commit_file(commit_file_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/commit_files/#{commit_file}")
      |> render(:show, commit_file: commit_file)
    end
  end

  def show(conn, %{"id" => id}) do
    commit_file = Repos.get_commit_file!(id)
    render(conn, :show, commit_file: commit_file)
  end

  def update(conn, %{"id" => id} = params) do
    commit_file = Repos.get_commit_file!(id)
    commit_file_params = params |> Map.get("commit_file", params) |> Map.delete("id")

    with {:ok, %CommitFile{} = commit_file} <-
           Repos.update_commit_file(commit_file, commit_file_params) do
      render(conn, :show, commit_file: commit_file)
    end
  end

  def delete(conn, %{"id" => id}) do
    commit_file = Repos.get_commit_file!(id)

    with {:ok, %CommitFile{}} <- Repos.delete_commit_file(commit_file) do
      send_resp(conn, :no_content, "")
    end
  end
end
