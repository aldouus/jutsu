defmodule JutsuWeb.CommitParentController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.CommitParent

  action_fallback JutsuWeb.FallbackController

  def index(conn, _params) do
    commit_parents = Repos.list_commit_parents()
    render(conn, :index, commit_parents: commit_parents)
  end

  def create(conn, params) do
    commit_parent_params = Map.get(params, "commit_parent", params)

    with {:ok, %CommitParent{} = commit_parent} <-
           Repos.create_commit_parent(commit_parent_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/commit_parents/#{commit_parent}")
      |> render(:show, commit_parent: commit_parent)
    end
  end

  def show(conn, %{"id" => id}) do
    commit_parent = Repos.get_commit_parent!(id)
    render(conn, :show, commit_parent: commit_parent)
  end

  def update(conn, %{"id" => id} = params) do
    commit_parent = Repos.get_commit_parent!(id)
    commit_parent_params = params |> Map.get("commit_parent", params) |> Map.delete("id")

    with {:ok, %CommitParent{} = commit_parent} <-
           Repos.update_commit_parent(commit_parent, commit_parent_params) do
      render(conn, :show, commit_parent: commit_parent)
    end
  end

  def delete(conn, %{"id" => id}) do
    commit_parent = Repos.get_commit_parent!(id)

    with {:ok, %CommitParent{}} <- Repos.delete_commit_parent(commit_parent) do
      send_resp(conn, :no_content, "")
    end
  end
end
