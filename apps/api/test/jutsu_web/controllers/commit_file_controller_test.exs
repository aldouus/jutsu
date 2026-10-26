defmodule JutsuWeb.CommitFileControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.CommitFile

  setup %{conn: conn} do
    user = user_fixture()
    make_admin(user)
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    repo = repository_fixture(%{owner_user_id: user.id})
    commit = commit_fixture(%{repository_id: repo.id})
    repo_file = file_fixture(%{repository_id: repo.id})

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token, repo: repo, commit: commit, repo_file: repo_file}
  end

  describe "index" do
    test "lists all commit_files", %{conn: conn} do
      conn = get(conn, ~p"/api/commit_files")
      assert json_response(conn, 200) == []
    end

    test "anonymous unscoped list does not leak private rows", %{
      commit: commit,
      repo_file: repo_file
    } do
      {:ok, _} =
        Jutsu.Repos.Commits.create_file(%{
          commit_id: commit.id,
          file_id: repo_file.id,
          change_type: "added"
        })

      conn = build_conn() |> put_req_header("accept", "application/json")
      conn = get(conn, ~p"/api/commit_files")
      assert json_response(conn, 200) == []
    end
  end

  describe "create commit_file" do
    test "renders commit_file when data is valid", %{
      conn: conn,
      commit: commit,
      repo_file: repo_file
    } do
      create_attrs = %{commit_id: commit.id, file_id: repo_file.id, change_type: "added"}
      conn = post(conn, ~p"/api/commit_files", create_attrs)
      assert %{"id" => _id} = json_response(conn, 201)
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/commit_files", %{commit_id: nil, file_id: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update commit_file" do
    setup [:create_commit_file]

    test "renders commit_file when data is valid", %{
      conn: conn,
      commit_file: %CommitFile{id: id} = commit_file
    } do
      update_attrs = %{change_type: "deleted"}
      conn = patch(conn, ~p"/api/commit_files/#{commit_file}", update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)
    end

    test "renders errors when data is invalid", %{conn: conn, commit_file: commit_file} do
      conn = patch(conn, ~p"/api/commit_files/#{commit_file}", %{commit_id: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete commit_file" do
    setup [:create_commit_file]

    test "deletes chosen commit_file", %{conn: conn, commit_file: commit_file, token: token} do
      conn = delete(conn, ~p"/api/commit_files/#{commit_file}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")
        |> get(~p"/api/commit_files/#{commit_file}")

      assert json_response(conn, 404)["error"] == "not_found"
    end
  end

  defp create_commit_file(_) do
    commit_file = commit_file_fixture()
    %{commit_file: commit_file}
  end
end
