defmodule JutsuWeb.PullRequestController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.PullRequest

  action_fallback JutsuWeb.FallbackController

  tags(["pull_requests"])

  operation(:index,
    summary: "List pull requests",
    parameters: [
      repository_id: [in: :query, description: "Repository ID", type: :string, required: true]
    ],
    responses: %{
      200 => Operation.response("PullRequests", "application/json", %Schema{type: :object}),
      400 => Operation.response("Bad Request", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, params) do
    with repo_id when is_binary(repo_id) <- Map.get(params, "repository_id") do
      conn =
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :read_repository,
          repo_id
        )

      current_user = conn.assigns[:current_user]

      %{entries: pull_requests, next_cursor: next} =
        Repos.list_pull_requests_visible_to_user(current_user, repo_id, params)

      render(conn, :index, pull_requests: pull_requests, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation(:create,
    summary: "Create pull request",
    request_body:
      Operation.request_body("PullRequest", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    pull_request_params = Map.get(params, "pull_request", params)

    case Map.get(pull_request_params, "repository_id") ||
           Map.get(pull_request_params, :repository_id) do
      repo_id when is_binary(repo_id) ->
        conn =
          JutsuWeb.Plugs.Authorize.authorize_repo(
            conn,
            :write_repository,
            repo_id
          )

        conn

      _ ->
        :ok
    end

    with {:ok, %PullRequest{} = pull_request} <- Repos.create_pull_request(pull_request_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/pull_requests/#{pull_request}")
      |> render(:show, pull_request: pull_request)
    end
  end

  operation(:show,
    summary: "Get pull request",
    parameters: [id: [in: :path, description: "PullRequest ID", type: :string, required: true]],
    responses: %{
      200 => Operation.response("PullRequest", "application/json", %Schema{type: :object})
    }
  )

  def show(conn, %{"id" => id}) do
    pull_request = Repos.get_pull_request!(id)

    conn =
      if pull_request.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :read_repository,
          pull_request.repository_id
        )
      else
        conn
      end

    render(conn, :show, pull_request: pull_request)
  end

  operation(:update,
    summary: "Update pull request",
    parameters: [id: [in: :path, description: "PullRequest ID", type: :string, required: true]],
    request_body:
      Operation.request_body("PullRequest", "application/json", %Schema{type: :object}),
    responses: %{
      200 => Operation.response("PullRequest", "application/json", %Schema{type: :object})
    }
  )

  def update(conn, %{"id" => id} = params) do
    pull_request = Repos.get_pull_request!(id)

    conn =
      if pull_request.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :write_repository,
          pull_request.repository_id
        )
      else
        conn
      end

    pull_request_params = params |> Map.get("pull_request", params) |> Map.delete("id")

    with {:ok, %PullRequest{} = pull_request} <-
           Repos.update_pull_request(pull_request, pull_request_params) do
      render(conn, :show, pull_request: pull_request)
    end
  end

  operation(:delete,
    summary: "Delete pull request",
    parameters: [id: [in: :path, description: "PullRequest ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    pull_request = Repos.get_pull_request!(id)

    conn =
      if pull_request.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :write_repository,
          pull_request.repository_id
        )
      else
        conn
      end

    with {:ok, %PullRequest{}} <- Repos.delete_pull_request(pull_request) do
      send_resp(conn, :no_content, "")
    end
  end
end
