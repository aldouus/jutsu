defmodule JutsuWeb.PullRequestAssigneeControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.ReposFixtures

  alias Jutsu.Repos.PullRequestAssignee

  @create_attrs %{

  }
  @update_attrs %{

  }
  @invalid_attrs %{}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all pull_request_assignees", %{conn: conn} do
      conn = get(conn, ~p"/api/pull_request_assignees")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create pull_request_assignee" do
    test "renders pull_request_assignee when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/pull_request_assignees", pull_request_assignee: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/pull_request_assignees/#{id}")

      assert %{
               "id" => ^id
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/pull_request_assignees", pull_request_assignee: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update pull_request_assignee" do
    setup [:create_pull_request_assignee]

    test "renders pull_request_assignee when data is valid", %{conn: conn, pull_request_assignee: %PullRequestAssignee{id: id} = pull_request_assignee} do
      conn = put(conn, ~p"/api/pull_request_assignees/#{pull_request_assignee}", pull_request_assignee: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/pull_request_assignees/#{id}")

      assert %{
               "id" => ^id
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, pull_request_assignee: pull_request_assignee} do
      conn = put(conn, ~p"/api/pull_request_assignees/#{pull_request_assignee}", pull_request_assignee: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete pull_request_assignee" do
    setup [:create_pull_request_assignee]

    test "deletes chosen pull_request_assignee", %{conn: conn, pull_request_assignee: pull_request_assignee} do
      conn = delete(conn, ~p"/api/pull_request_assignees/#{pull_request_assignee}")
      assert response(conn, 204)

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/pull_request_assignees/#{pull_request_assignee}")
      end
    end
  end

  defp create_pull_request_assignee(_) do
    pull_request_assignee = pull_request_assignee_fixture()
    %{pull_request_assignee: pull_request_assignee}
  end
end
