defmodule JutsuWeb.CommitControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.Commit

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
    test "lists all commits", %{conn: conn, repository: repo} do
      conn = get(conn, ~p"/api/commits?repository_id=#{repo.id}")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create commit" do
    test "renders commit when data is valid", %{conn: conn, repository: repo} do
      create_attrs = %{
        repository_id: repo.id,
        sha: "abc123unique",
        message: "some message",
        committed_at: "2025-09-15T14:16:00.000000Z"
      }

      conn = post(conn, ~p"/api/commits", create_attrs)

      assert %{"id" => _id, "message" => "some message", "sha" => "abc123unique"} =
               json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, repository: repo} do
      invalid_attrs = %{repository_id: repo.id, message: nil, sha: nil, committed_at: nil}
      conn = post(conn, ~p"/api/commits", invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update commit" do
    setup %{repository: repo} do
      commit = commit_fixture(%{repository_id: repo.id})
      %{commit: commit}
    end

    test "renders commit when data is valid", %{conn: conn, commit: %Commit{id: id} = commit} do
      update_attrs = %{message: "some updated message", sha: "updated_sha_123"}
      conn = patch(conn, ~p"/api/commits/#{commit}", update_attrs)
      assert %{"id" => ^id, "message" => "some updated message"} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, commit: commit} do
      conn = patch(conn, ~p"/api/commits/#{commit}", %{message: nil, sha: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete commit" do
    setup %{repository: repo} do
      commit = commit_fixture(%{repository_id: repo.id})
      %{commit: commit}
    end

    test "deletes chosen commit", %{conn: conn, commit: commit, token: token} do
      conn = delete(conn, ~p"/api/commits/#{commit}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/commits/#{commit}")
      end
    end
  end
end
