defmodule JutsuWeb.RepositoryController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.Repository

  action_fallback JutsuWeb.FallbackController

  def index(conn, params) do
    %{entries: repositories, next_cursor: next} = Repos.list_repositories_paginated(params)
    render(conn, :index, repositories: repositories, next_cursor: next)
  end

  def create(conn, params) do
    repository_params = Map.get(params, "repository", params)

    with {:ok, %Repository{} = repository} <- Repos.create_repository(repository_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/repositories/#{repository}")
      |> render(:show, repository: repository)
    end
  end

  def show(conn, %{"id" => id}) do
    repository = Repos.get_repository!(id)
    render(conn, :show, repository: repository)
  end

  def update(conn, %{"id" => id} = params) do
    repository = Repos.get_repository!(id)
    repository_params = params |> Map.get("repository", params) |> Map.delete("id")

    with {:ok, %Repository{} = repository} <-
           Repos.update_repository(repository, repository_params) do
      render(conn, :show, repository: repository)
    end
  end

  def delete(conn, %{"id" => id}) do
    repository = Repos.get_repository!(id)

    with {:ok, %Repository{}} <- Repos.delete_repository(repository) do
      send_resp(conn, :no_content, "")
    end
  end
end
