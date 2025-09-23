defmodule JutsuWeb.RepositoryCollaboratorController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.RepositoryCollaborator

  action_fallback JutsuWeb.FallbackController

  def index(conn, params) do
    with repo_id when is_binary(repo_id) <- Map.get(params, "repository_id") do
      JutsuWeb.Plugs.Authorize.authorize_repo(conn, :read_repository, repo_id)

      %{entries: repository_collaborators, next_cursor: next} =
        Repos.list_repository_collaborators_by_repository_paginated(repo_id, params)

      render(conn, :index, repository_collaborators: repository_collaborators, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  def create(conn, %{"repository_collaborator" => repository_collaborator_params}) do
    case Map.get(repository_collaborator_params, "repository_id") ||
           Map.get(repository_collaborator_params, :repository_id) do
      repo_id when is_binary(repo_id) ->
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, repo_id)

      _ ->
        :ok
    end

    with {:ok, %RepositoryCollaborator{} = repository_collaborator} <-
           Repos.create_repository_collaborator(repository_collaborator_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/repository_collaborators/#{repository_collaborator}")
      |> render(:show, repository_collaborator: repository_collaborator)
    end
  end

  def show(conn, %{"id" => id}) do
    repository_collaborator = Repos.get_repository_collaborator!(id)

    if repository_collaborator.repository_id,
      do:
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :read_repository,
          repository_collaborator.repository_id
        )

    render(conn, :show, repository_collaborator: repository_collaborator)
  end

  def update(conn, %{"id" => id, "repository_collaborator" => repository_collaborator_params}) do
    repository_collaborator = Repos.get_repository_collaborator!(id)

    if repository_collaborator.repository_id,
      do:
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :write_repository,
          repository_collaborator.repository_id
        )

    with {:ok, %RepositoryCollaborator{} = repository_collaborator} <-
           Repos.update_repository_collaborator(
             repository_collaborator,
             repository_collaborator_params
           ) do
      render(conn, :show, repository_collaborator: repository_collaborator)
    end
  end

  def delete(conn, %{"id" => id}) do
    repository_collaborator = Repos.get_repository_collaborator!(id)

    if repository_collaborator.repository_id,
      do:
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :write_repository,
          repository_collaborator.repository_id
        )

    with {:ok, %RepositoryCollaborator{}} <-
           Repos.delete_repository_collaborator(repository_collaborator) do
      send_resp(conn, :no_content, "")
    end
  end
end
