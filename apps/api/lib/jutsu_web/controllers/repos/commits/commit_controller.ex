defmodule JutsuWeb.CommitController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.Commit

  action_fallback JutsuWeb.FallbackController

  def index(conn, params) do
    with repo_id when is_binary(repo_id) <- Map.get(params, "repository_id") do
      %{entries: commits, next_cursor: next} =
        Repos.list_commits_by_repository_paginated(repo_id, params)

      render(conn, :index, commits: commits, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  def create(conn, params) do
    commit_params = Map.get(params, "commit", params)

    with {:ok, %Commit{} = commit} <- Repos.create_commit(commit_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/commits/#{commit}")
      |> render(:show, commit: commit)
    end
  end

  def show(conn, %{"id" => id}) do
    commit = Repos.get_commit!(id)
    render(conn, :show, commit: commit)
  end

  def update(conn, %{"id" => id} = params) do
    commit = Repos.get_commit!(id)
    commit_params = params |> Map.get("commit", params) |> Map.delete("id")

    with {:ok, %Commit{} = commit} <- Repos.update_commit(commit, commit_params) do
      render(conn, :show, commit: commit)
    end
  end

  def delete(conn, %{"id" => id}) do
    commit = Repos.get_commit!(id)

    with {:ok, %Commit{}} <- Repos.delete_commit(commit) do
      send_resp(conn, :no_content, "")
    end
  end
end
