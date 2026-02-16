defmodule JutsuWeb.IssueAssigneeControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.IssueAssignee

  setup %{conn: conn} do
    user = user_fixture()
    make_admin(user)
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    repo = repository_fixture()
    target_user = user_fixture()
    issue = issue_fixture(%{repository_id: repo.id})

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token, repo: repo, target_user: target_user, issue: issue}
  end

  describe "index" do
    test "lists all issue_assignees", %{conn: conn} do
      conn = get(conn, ~p"/api/issue_assignees")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create issue_assignee" do
    test "renders issue_assignee when data is valid", %{conn: conn, target_user: target_user, issue: issue} do
      create_attrs = %{user_id: target_user.id, issue_id: issue.id}
      conn = post(conn, ~p"/api/issue_assignees", create_attrs)
      assert %{"id" => _id} = json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/issue_assignees", %{user_id: nil, issue_id: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update issue_assignee" do
    setup [:create_issue_assignee]

    test "renders issue_assignee when data is valid", %{conn: conn, issue_assignee: %IssueAssignee{id: id} = issue_assignee} do
      another_user = user_fixture()
      update_attrs = %{user_id: another_user.id}
      conn = patch(conn, ~p"/api/issue_assignees/#{issue_assignee}", update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, issue_assignee: issue_assignee} do
      conn = patch(conn, ~p"/api/issue_assignees/#{issue_assignee}", %{user_id: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete issue_assignee" do
    setup [:create_issue_assignee]

    test "deletes chosen issue_assignee", %{conn: conn, issue_assignee: issue_assignee, token: token} do
      conn = delete(conn, ~p"/api/issue_assignees/#{issue_assignee}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/issue_assignees/#{issue_assignee}")
      end
    end
  end

  defp create_issue_assignee(_) do
    issue_assignee = issue_assignee_fixture()
    %{issue_assignee: issue_assignee}
  end
end
