defmodule JutsuWeb.RepositoryController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.Repository

  action_fallback JutsuWeb.FallbackController

  tags(["repositories"])

  operation(:index,
    summary: "List repositories",
    responses: %{
      200 => Operation.response("Repositories", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, params) do
    current_user = conn.assigns[:current_user]

    %{entries: repositories, next_cursor: next} =
      Repos.list_repositories_visible_to_user(current_user, params)

    render(conn, :index, repositories: repositories, next_cursor: next)
  end

  operation(:create,
    summary: "Create repository",
    request_body:
      Operation.request_body("Repository", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    repository_params = Map.get(params, "repository", params)

    with {:ok, %Repository{} = repository} <- Repos.create_repository(repository_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/repositories/#{repository}")
      |> render(:show, repository: repository)
    end
  end

  operation(:show,
    summary: "Get repository",
    parameters: [id: [in: :path, description: "Repository ID", type: :string, required: true]],
    responses: %{
      200 => Operation.response("Repository", "application/json", %Schema{type: :object})
    }
  )

  def show(conn, %{"id" => _id}) do
    conn =
      JutsuWeb.Plugs.Authorize.call(
        conn,
        action: :read_repository,
        policy: JutsuWeb.Policies.RepoPolicy,
        load: :repo_by_id_param
      )

    render(conn, :show, repository: conn.assigns[:auth_target])
  end

  operation(:update,
    summary: "Update repository",
    parameters: [id: [in: :path, description: "Repository ID", type: :string, required: true]],
    request_body:
      Operation.request_body("Repository", "application/json", %Schema{type: :object}),
    responses: %{
      200 => Operation.response("Repository", "application/json", %Schema{type: :object})
    }
  )

  def update(conn, %{"id" => _id} = params) do
    conn =
      JutsuWeb.Plugs.Authorize.call(
        conn,
        action: :update_repository,
        policy: JutsuWeb.Policies.RepoPolicy,
        load: :repo_by_id_param
      )

    repository_params = params |> Map.get("repository", params) |> Map.delete("id")

    with {:ok, %Repository{} = repository} <-
           Repos.update_repository(conn.assigns[:auth_target], repository_params) do
      render(conn, :show, repository: repository)
    end
  end

  operation(:delete,
    summary: "Delete repository",
    parameters: [id: [in: :path, description: "Repository ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => _id}) do
    conn =
      JutsuWeb.Plugs.Authorize.call(
        conn,
        action: :delete_repository,
        policy: JutsuWeb.Policies.RepoPolicy,
        load: :repo_by_id_param
      )

    with {:ok, %Repository{}} <- Repos.delete_repository(conn.assigns[:auth_target]) do
      send_resp(conn, :no_content, "")
    end
  end
end
