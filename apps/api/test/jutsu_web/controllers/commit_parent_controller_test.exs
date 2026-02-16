defmodule JutsuWeb.CommitParentControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.CommitParent

  setup %{conn: conn} do
    user = user_fixture()
    make_admin(user)
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    repo = repository_fixture()
    commit1 = commit_fixture(%{repository_id: repo.id})
    commit2 = commit_fixture(%{repository_id: repo.id})

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token, repo: repo, commit1: commit1, commit2: commit2}
  end

  describe "index" do
    test "lists all commit_parents", %{conn: conn} do
      conn = get(conn, ~p"/api/commit_parents")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create commit_parent" do
    test "renders commit_parent when data is valid", %{conn: conn, commit1: commit1, commit2: commit2} do
      create_attrs = %{commit_id: commit1.id, parent_commit_id: commit2.id}
      conn = post(conn, ~p"/api/commit_parents", create_attrs)
      assert %{"id" => _id} = json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/commit_parents", %{commit_id: nil, parent_commit_id: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update commit_parent" do
    setup [:create_commit_parent]

    test "renders commit_parent when data is valid", %{conn: conn, commit_parent: %CommitParent{id: id} = commit_parent, repo: repo} do
      new_parent = commit_fixture(%{repository_id: repo.id})
      update_attrs = %{parent_commit_id: new_parent.id}
      conn = patch(conn, ~p"/api/commit_parents/#{commit_parent}", update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, commit_parent: commit_parent} do
      conn = patch(conn, ~p"/api/commit_parents/#{commit_parent}", %{commit_id: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete commit_parent" do
    setup [:create_commit_parent]

    test "deletes chosen commit_parent", %{conn: conn, commit_parent: commit_parent, token: token} do
      conn = delete(conn, ~p"/api/commit_parents/#{commit_parent}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/commit_parents/#{commit_parent}")
      end
    end
  end

  defp create_commit_parent(_) do
    commit_parent = commit_parent_fixture()
    %{commit_parent: commit_parent}
  end
end
