defmodule JutsuWeb.PullRequestAssigneeControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.PullRequestAssignee

  setup %{conn: conn} do
    user = user_fixture()
    make_admin(user)
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    repo = repository_fixture(%{owner_user_id: user.id})
    target_user = user_fixture()
    pull_request = pull_request_fixture(%{repository_id: repo.id, author_id: user.id})

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token, repo: repo, target_user: target_user, pull_request: pull_request}
  end

  describe "index" do
    test "lists all pull_request_assignees", %{conn: conn} do
      conn = get(conn, ~p"/api/pull_request_assignees")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create pull_request_assignee" do
    test "renders pull_request_assignee when data is valid", %{conn: conn, target_user: target_user, pull_request: pull_request} do
      create_attrs = %{user_id: target_user.id, pull_request_id: pull_request.id}
      conn = post(conn, ~p"/api/pull_request_assignees", create_attrs)
      assert %{"id" => _id} = json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/pull_request_assignees", %{user_id: nil, pull_request_id: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update pull_request_assignee" do
    setup [:create_pull_request_assignee]

    test "renders pull_request_assignee when data is valid", %{conn: conn, pull_request_assignee: %PullRequestAssignee{id: id} = pull_request_assignee} do
      another_user = user_fixture()
      update_attrs = %{user_id: another_user.id}
      conn = patch(conn, ~p"/api/pull_request_assignees/#{pull_request_assignee}", update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, pull_request_assignee: pull_request_assignee} do
      conn = patch(conn, ~p"/api/pull_request_assignees/#{pull_request_assignee}", %{user_id: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete pull_request_assignee" do
    setup [:create_pull_request_assignee]

    test "deletes chosen pull_request_assignee", %{conn: conn, pull_request_assignee: pull_request_assignee, token: token} do
      conn = delete(conn, ~p"/api/pull_request_assignees/#{pull_request_assignee}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/pull_request_assignees/#{pull_request_assignee}")
      end
    end
  end

  defp create_pull_request_assignee(%{user: user, repo: repo}) do
    pr = pull_request_fixture(%{repository_id: repo.id, author_id: user.id})
    assignee_user = user_fixture()
    pull_request_assignee = pull_request_assignee_fixture(%{user_id: assignee_user.id, pull_request_id: pr.id})
    %{pull_request_assignee: pull_request_assignee}
  end
end
