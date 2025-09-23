defmodule JutsuWeb.IssueAssigneeController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.IssueAssignee

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags(["issue_assignees"])

  operation(:index,
    summary: "List issue assignees",
    responses: %{
      200 => Operation.response("IssueAssignees", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, _params) do
    issue_assignees = Repos.list_issue_assignees()
    render(conn, :index, issue_assignees: issue_assignees)
  end

  operation(:create,
    summary: "Create issue assignee",
    request_body:
      Operation.request_body("IssueAssignee", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    issue_assignee_params = Map.get(params, "issue_assignee", params)

    with {:ok, %IssueAssignee{} = issue_assignee} <-
           Repos.create_issue_assignee(issue_assignee_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/issue_assignees/#{issue_assignee}")
      |> render(:show, issue_assignee: issue_assignee)
    end
  end

  operation(:show,
    summary: "Get issue assignee",
    parameters: [id: [in: :path, description: "IssueAssignee ID", type: :string, required: true]],
    responses: %{
      200 => Operation.response("IssueAssignee", "application/json", %Schema{type: :object})
    }
  )

  def show(conn, %{"id" => id}) do
    issue_assignee = Repos.get_issue_assignee!(id)
    render(conn, :show, issue_assignee: issue_assignee)
  end

  operation(:update,
    summary: "Update issue assignee",
    parameters: [id: [in: :path, description: "IssueAssignee ID", type: :string, required: true]],
    request_body:
      Operation.request_body("IssueAssignee", "application/json", %Schema{type: :object}),
    responses: %{
      200 => Operation.response("IssueAssignee", "application/json", %Schema{type: :object})
    }
  )

  def update(conn, %{"id" => id} = params) do
    issue_assignee = Repos.get_issue_assignee!(id)
    issue_assignee_params = params |> Map.get("issue_assignee", params) |> Map.delete("id")

    with {:ok, %IssueAssignee{} = issue_assignee} <-
           Repos.update_issue_assignee(issue_assignee, issue_assignee_params) do
      render(conn, :show, issue_assignee: issue_assignee)
    end
  end

  operation(:delete,
    summary: "Delete issue assignee",
    parameters: [id: [in: :path, description: "IssueAssignee ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    issue_assignee = Repos.get_issue_assignee!(id)

    with {:ok, %IssueAssignee{}} <- Repos.delete_issue_assignee(issue_assignee) do
      send_resp(conn, :no_content, "")
    end
  end
end
