defmodule JutsuWeb.IssueAssigneeController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.IssueAssignee

  action_fallback JutsuWeb.FallbackController

  def index(conn, _params) do
    issue_assignees = Repos.list_issue_assignees()
    render(conn, :index, issue_assignees: issue_assignees)
  end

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

  def show(conn, %{"id" => id}) do
    issue_assignee = Repos.get_issue_assignee!(id)
    render(conn, :show, issue_assignee: issue_assignee)
  end

  def update(conn, %{"id" => id} = params) do
    issue_assignee = Repos.get_issue_assignee!(id)
    issue_assignee_params = params |> Map.get("issue_assignee", params) |> Map.delete("id")

    with {:ok, %IssueAssignee{} = issue_assignee} <-
           Repos.update_issue_assignee(issue_assignee, issue_assignee_params) do
      render(conn, :show, issue_assignee: issue_assignee)
    end
  end

  def delete(conn, %{"id" => id}) do
    issue_assignee = Repos.get_issue_assignee!(id)

    with {:ok, %IssueAssignee{}} <- Repos.delete_issue_assignee(issue_assignee) do
      send_resp(conn, :no_content, "")
    end
  end
end
