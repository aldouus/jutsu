defmodule JutsuWeb.PullRequestAssigneeController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.PullRequestAssignee

  action_fallback JutsuWeb.FallbackController

  tags(["pull_request_assignees"])

  operation(:index,
    summary: "List pull request assignees",
    responses: %{
      200 =>
        Operation.response("PullRequestAssignees", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, _params) do
    pull_request_assignees = Repos.list_pull_request_assignees()
    render(conn, :index, pull_request_assignees: pull_request_assignees)
  end

  operation(:create,
    summary: "Create pull request assignee",
    request_body:
      Operation.request_body("PullRequestAssignee", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    pull_request_assignee_params = Map.get(params, "pull_request_assignee", params)

    with {:ok, %PullRequestAssignee{} = pull_request_assignee} <-
           Repos.create_pull_request_assignee(pull_request_assignee_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/pull_request_assignees/#{pull_request_assignee}")
      |> render(:show, pull_request_assignee: pull_request_assignee)
    end
  end

  operation(:show,
    summary: "Get pull request assignee",
    parameters: [
      id: [in: :path, description: "PullRequestAssignee ID", type: :string, required: true]
    ],
    responses: %{
      200 => Operation.response("PullRequestAssignee", "application/json", %Schema{type: :object})
    }
  )

  def show(conn, %{"id" => id}) do
    pull_request_assignee = Repos.get_pull_request_assignee!(id)
    render(conn, :show, pull_request_assignee: pull_request_assignee)
  end

  operation(:update,
    summary: "Update pull request assignee",
    parameters: [
      id: [in: :path, description: "PullRequestAssignee ID", type: :string, required: true]
    ],
    request_body:
      Operation.request_body("PullRequestAssignee", "application/json", %Schema{type: :object}),
    responses: %{
      200 => Operation.response("PullRequestAssignee", "application/json", %Schema{type: :object})
    }
  )

  def update(conn, %{"id" => id} = params) do
    pull_request_assignee = Repos.get_pull_request_assignee!(id)

    pull_request_assignee_params =
      params |> Map.get("pull_request_assignee", params) |> Map.delete("id")

    with {:ok, %PullRequestAssignee{} = pull_request_assignee} <-
           Repos.update_pull_request_assignee(pull_request_assignee, pull_request_assignee_params) do
      render(conn, :show, pull_request_assignee: pull_request_assignee)
    end
  end

  operation(:delete,
    summary: "Delete pull request assignee",
    parameters: [
      id: [in: :path, description: "PullRequestAssignee ID", type: :string, required: true]
    ],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    pull_request_assignee = Repos.get_pull_request_assignee!(id)

    with {:ok, %PullRequestAssignee{}} <-
           Repos.delete_pull_request_assignee(pull_request_assignee) do
      send_resp(conn, :no_content, "")
    end
  end
end
