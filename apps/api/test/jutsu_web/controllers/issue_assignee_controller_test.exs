defmodule JutsuWeb.IssueAssigneeControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.ReposFixtures

  alias Jutsu.Repos.IssueAssignee

  @create_attrs %{

  }
  @update_attrs %{

  }
  @invalid_attrs %{}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all issue_assignees", %{conn: conn} do
      conn = get(conn, ~p"/api/issue_assignees")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create issue_assignee" do
    test "renders issue_assignee when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/issue_assignees", issue_assignee: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/issue_assignees/#{id}")

      assert %{
               "id" => ^id
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/issue_assignees", issue_assignee: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update issue_assignee" do
    setup [:create_issue_assignee]

    test "renders issue_assignee when data is valid", %{conn: conn, issue_assignee: %IssueAssignee{id: id} = issue_assignee} do
      conn = put(conn, ~p"/api/issue_assignees/#{issue_assignee}", issue_assignee: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/issue_assignees/#{id}")

      assert %{
               "id" => ^id
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, issue_assignee: issue_assignee} do
      conn = put(conn, ~p"/api/issue_assignees/#{issue_assignee}", issue_assignee: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete issue_assignee" do
    setup [:create_issue_assignee]

    test "deletes chosen issue_assignee", %{conn: conn, issue_assignee: issue_assignee} do
      conn = delete(conn, ~p"/api/issue_assignees/#{issue_assignee}")
      assert response(conn, 204)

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
