defmodule JutsuWeb.IssueController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.Issue

  action_fallback JutsuWeb.FallbackController

  tags(["issues"])

  operation(:index,
    summary: "List issues",
    parameters: [
      repository_id: [in: :query, description: "Repository ID", type: :string, required: true]
    ],
    responses: %{
      200 => Operation.response("Issues", "application/json", %Schema{type: :object}),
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

      %{entries: issues, next_cursor: next} =
        Repos.list_issues_visible_to_user(current_user, repo_id, params)

      render(conn, :index, issues: issues, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation(:create,
    summary: "Create issue",
    request_body: Operation.request_body("Issue", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    issue_params = Map.get(params, "issue", params)

    case Map.get(issue_params, "repository_id") || Map.get(issue_params, :repository_id) do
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

    with {:ok, %Issue{} = issue} <- Repos.create_issue(issue_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/issues/#{issue}")
      |> render(:show, issue: issue)
    end
  end

  operation(:show,
    summary: "Get issue",
    parameters: [id: [in: :path, description: "Issue ID", type: :string, required: true]],
    responses: %{200 => Operation.response("Issue", "application/json", %Schema{type: :object})}
  )

  def show(conn, %{"id" => id}) do
    issue = Repos.get_issue!(id)

    conn =
      if issue.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :read_repository, issue.repository_id)
      else
        conn
      end

    render(conn, :show, issue: issue)
  end

  operation(:update,
    summary: "Update issue",
    parameters: [id: [in: :path, description: "Issue ID", type: :string, required: true]],
    request_body: Operation.request_body("Issue", "application/json", %Schema{type: :object}),
    responses: %{200 => Operation.response("Issue", "application/json", %Schema{type: :object})}
  )

  def update(conn, %{"id" => id} = params) do
    issue = Repos.get_issue!(id)

    conn =
      if issue.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, issue.repository_id)
      else
        conn
      end

    issue_params = params |> Map.get("issue", params) |> Map.delete("id")

    with {:ok, %Issue{} = issue} <- Repos.update_issue(issue, issue_params) do
      render(conn, :show, issue: issue)
    end
  end

  operation(:delete,
    summary: "Delete issue",
    parameters: [id: [in: :path, description: "Issue ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    issue = Repos.get_issue!(id)

    conn =
      if issue.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, issue.repository_id)
      else
        conn
      end

    with {:ok, %Issue{}} <- Repos.delete_issue(issue) do
      send_resp(conn, :no_content, "")
    end
  end
end
