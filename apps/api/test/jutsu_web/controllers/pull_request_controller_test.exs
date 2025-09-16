defmodule JutsuWeb.PullRequestControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.ReposFixtures

  alias Jutsu.Repos.PullRequest

  @create_attrs %{
    status: "some status",
    title: "some title",
    merged_at: ~U[2025-09-15 14:22:00.000000Z],
    closed_at: ~U[2025-09-15 14:22:00.000000Z]
  }
  @update_attrs %{
    status: "some updated status",
    title: "some updated title",
    merged_at: ~U[2025-09-16 14:22:00.000000Z],
    closed_at: ~U[2025-09-16 14:22:00.000000Z]
  }
  @invalid_attrs %{status: nil, title: nil, merged_at: nil, closed_at: nil}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all pull_requests", %{conn: conn} do
      conn = get(conn, ~p"/api/pull_requests")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create pull_request" do
    test "renders pull_request when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/pull_requests", pull_request: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/pull_requests/#{id}")

      assert %{
               "id" => ^id,
               "closed_at" => "2025-09-15T14:22:00.000000Z",
               "merged_at" => "2025-09-15T14:22:00.000000Z",
               "status" => "some status",
               "title" => "some title"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/pull_requests", pull_request: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update pull_request" do
    setup [:create_pull_request]

    test "renders pull_request when data is valid", %{conn: conn, pull_request: %PullRequest{id: id} = pull_request} do
      conn = put(conn, ~p"/api/pull_requests/#{pull_request}", pull_request: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/pull_requests/#{id}")

      assert %{
               "id" => ^id,
               "closed_at" => "2025-09-16T14:22:00.000000Z",
               "merged_at" => "2025-09-16T14:22:00.000000Z",
               "status" => "some updated status",
               "title" => "some updated title"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, pull_request: pull_request} do
      conn = put(conn, ~p"/api/pull_requests/#{pull_request}", pull_request: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete pull_request" do
    setup [:create_pull_request]

    test "deletes chosen pull_request", %{conn: conn, pull_request: pull_request} do
      conn = delete(conn, ~p"/api/pull_requests/#{pull_request}")
      assert response(conn, 204)

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/pull_requests/#{pull_request}")
      end
    end
  end

  defp create_pull_request(_) do
    pull_request = pull_request_fixture()
    %{pull_request: pull_request}
  end
end
