defmodule JutsuWeb.PullRequestControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.PullRequest

  setup %{conn: conn} do
    user = user_fixture()
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)
    repository = repository_fixture(%{owner_user_id: user.id})
    source_bookmark = bookmark_fixture(%{repository_id: repository.id, name: "source-branch"})
    target_bookmark = bookmark_fixture(%{repository_id: repository.id, name: "target-branch"})

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok,
     conn: conn,
     user: user,
     token: token,
     repository: repository,
     source_bookmark: source_bookmark,
     target_bookmark: target_bookmark}
  end

  describe "index" do
    test "lists all pull_requests", %{conn: conn, repository: repo} do
      conn = get(conn, ~p"/api/pull_requests?repository_id=#{repo.id}")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create pull_request" do
    test "renders pull_request when data is valid", %{
      conn: conn,
      repository: repo,
      user: user,
      source_bookmark: source,
      target_bookmark: target
    } do
      create_attrs = %{
        repository_id: repo.id,
        title: "some title",
        status: "open",
        source_bookmark_id: source.id,
        target_bookmark_id: target.id,
        author_id: user.id
      }

      conn = post(conn, ~p"/api/pull_requests", create_attrs)
      assert %{"id" => _id, "title" => "some title", "status" => "open"} = json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, repository: repo} do
      invalid_attrs = %{repository_id: repo.id, status: nil, title: nil}
      conn = post(conn, ~p"/api/pull_requests", invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update pull_request" do
    setup %{repository: repo, user: user} do
      pull_request = pull_request_fixture(%{repository_id: repo.id, author_id: user.id})
      %{pull_request: pull_request}
    end

    test "renders pull_request when data is valid", %{conn: conn, pull_request: %PullRequest{id: id} = pull_request} do
      update_attrs = %{title: "some updated title", status: "closed"}
      conn = patch(conn, ~p"/api/pull_requests/#{pull_request}", update_attrs)
      assert %{"id" => ^id, "title" => "some updated title", "status" => "closed"} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, pull_request: pull_request} do
      conn = patch(conn, ~p"/api/pull_requests/#{pull_request}", %{title: nil, status: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete pull_request" do
    setup %{repository: repo, user: user} do
      pull_request = pull_request_fixture(%{repository_id: repo.id, author_id: user.id})
      %{pull_request: pull_request}
    end

    test "deletes chosen pull_request", %{conn: conn, pull_request: pull_request, token: token} do
      conn = delete(conn, ~p"/api/pull_requests/#{pull_request}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/pull_requests/#{pull_request}")
      end
    end
  end
end
