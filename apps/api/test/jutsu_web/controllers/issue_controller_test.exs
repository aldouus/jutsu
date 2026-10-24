defmodule JutsuWeb.IssueControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.Issue

  setup %{conn: conn} do
    user = user_fixture()
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)
    repository = repository_fixture(%{owner_user_id: user.id})

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token, repository: repository}
  end

  describe "index" do
    test "lists all issues", %{conn: conn, repository: repo} do
      conn = get(conn, ~p"/api/issues?repository_id=#{repo.id}")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create issue" do
    test "renders issue when data is valid", %{conn: conn, repository: repo} do
      create_attrs = %{
        repository_id: repo.id,
        title: "some title",
        status: "open",
        closed_at: "2025-09-15T14:24:00.000000Z"
      }

      conn = post(conn, ~p"/api/issues", create_attrs)

      assert %{"id" => _id, "title" => "some title", "status" => "open"} =
               json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, repository: repo} do
      invalid_attrs = %{repository_id: repo.id, status: nil, title: nil}
      conn = post(conn, ~p"/api/issues", invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end

    test "outsider create is forbidden and writes nothing", %{repository: repo} do
      outsider = user_fixture()
      {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(outsider)
      before = Jutsu.Repo.aggregate(Issue, :count, :id)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("content-type", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")
        |> post(~p"/api/issues", %{
          repository_id: repo.id,
          title: "dave-idor",
          status: "open"
        })

      assert json_response(conn, 403)["error"] == "forbidden"
      assert Jutsu.Repo.aggregate(Issue, :count, :id) == before
    end
  end

  describe "update issue" do
    setup %{repository: repo} do
      issue = issue_fixture(%{repository_id: repo.id})
      %{issue: issue}
    end

    test "renders issue when data is valid", %{conn: conn, issue: %Issue{id: id} = issue} do
      update_attrs = %{title: "some updated title", status: "closed"}
      conn = patch(conn, ~p"/api/issues/#{issue}", update_attrs)

      assert %{"id" => ^id, "title" => "some updated title", "status" => "closed"} =
               json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, issue: issue} do
      conn = patch(conn, ~p"/api/issues/#{issue}", %{title: nil, status: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end

    test "update ignores a foreign repository_id", %{
      conn: conn,
      issue: issue,
      repository: repo
    } do
      other = repository_fixture()

      conn =
        patch(conn, ~p"/api/issues/#{issue}", %{
          title: "stays-home",
          repository_id: other.id
        })

      assert %{"title" => "stays-home"} = json_response(conn, 200)["data"]
      assert Jutsu.Repos.Issues.get!(issue.id).repository_id == repo.id
    end
  end

  describe "delete issue" do
    setup %{repository: repo} do
      issue = issue_fixture(%{repository_id: repo.id})
      %{issue: issue}
    end

    test "deletes chosen issue", %{conn: conn, issue: issue, token: token} do
      conn = delete(conn, ~p"/api/issues/#{issue}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/issues/#{issue}")
      end
    end
  end
end
