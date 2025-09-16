defmodule JutsuWeb.IssueController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.Issue

  action_fallback JutsuWeb.FallbackController

  def index(conn, params) do
    with repo_id when is_binary(repo_id) <- Map.get(params, "repository_id") do
      %{entries: issues, next_cursor: next} =
        Repos.list_issues_by_repository_paginated(repo_id, params)

      render(conn, :index, issues: issues, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  def create(conn, params) do
    issue_params = Map.get(params, "issue", params)

    with {:ok, %Issue{} = issue} <- Repos.create_issue(issue_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/issues/#{issue}")
      |> render(:show, issue: issue)
    end
  end

  def show(conn, %{"id" => id}) do
    issue = Repos.get_issue!(id)
    render(conn, :show, issue: issue)
  end

  def update(conn, %{"id" => id} = params) do
    issue = Repos.get_issue!(id)
    issue_params = params |> Map.get("issue", params) |> Map.delete("id")

    with {:ok, %Issue{} = issue} <- Repos.update_issue(issue, issue_params) do
      render(conn, :show, issue: issue)
    end
  end

  def delete(conn, %{"id" => id}) do
    issue = Repos.get_issue!(id)

    with {:ok, %Issue{}} <- Repos.delete_issue(issue) do
      send_resp(conn, :no_content, "")
    end
  end
end
