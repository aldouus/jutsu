defmodule JutsuWeb.IssueControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.ReposFixtures

  alias Jutsu.Repos.Issue

  @create_attrs %{
    status: "some status",
    title: "some title",
    closed_at: ~U[2025-09-15 14:24:00.000000Z]
  }
  @update_attrs %{
    status: "some updated status",
    title: "some updated title",
    closed_at: ~U[2025-09-16 14:24:00.000000Z]
  }
  @invalid_attrs %{status: nil, title: nil, closed_at: nil}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all issues", %{conn: conn} do
      conn = get(conn, ~p"/api/issues")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create issue" do
    test "renders issue when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/issues", issue: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/issues/#{id}")

      assert %{
               "id" => ^id,
               "closed_at" => "2025-09-15T14:24:00.000000Z",
               "status" => "some status",
               "title" => "some title"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/issues", issue: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update issue" do
    setup [:create_issue]

    test "renders issue when data is valid", %{conn: conn, issue: %Issue{id: id} = issue} do
      conn = put(conn, ~p"/api/issues/#{issue}", issue: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/issues/#{id}")

      assert %{
               "id" => ^id,
               "closed_at" => "2025-09-16T14:24:00.000000Z",
               "status" => "some updated status",
               "title" => "some updated title"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, issue: issue} do
      conn = put(conn, ~p"/api/issues/#{issue}", issue: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete issue" do
    setup [:create_issue]

    test "deletes chosen issue", %{conn: conn, issue: issue} do
      conn = delete(conn, ~p"/api/issues/#{issue}")
      assert response(conn, 204)

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/issues/#{issue}")
      end
    end
  end

  defp create_issue(_) do
    issue = issue_fixture()
    %{issue: issue}
  end
end
