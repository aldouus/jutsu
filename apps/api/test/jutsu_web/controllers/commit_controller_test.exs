defmodule JutsuWeb.CommitControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.ReposFixtures

  alias Jutsu.Repos.Commit

  @create_attrs %{
    message: "some message",
    sha: "some sha",
    committed_at: ~U[2025-09-15 14:16:00.000000Z]
  }
  @update_attrs %{
    message: "some updated message",
    sha: "some updated sha",
    committed_at: ~U[2025-09-16 14:16:00.000000Z]
  }
  @invalid_attrs %{message: nil, sha: nil, committed_at: nil}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all commits", %{conn: conn} do
      conn = get(conn, ~p"/api/commits")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create commit" do
    test "renders commit when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/commits", commit: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/commits/#{id}")

      assert %{
               "id" => ^id,
               "committed_at" => "2025-09-15T14:16:00.000000Z",
               "message" => "some message",
               "sha" => "some sha"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/commits", commit: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update commit" do
    setup [:create_commit]

    test "renders commit when data is valid", %{conn: conn, commit: %Commit{id: id} = commit} do
      conn = put(conn, ~p"/api/commits/#{commit}", commit: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/commits/#{id}")

      assert %{
               "id" => ^id,
               "committed_at" => "2025-09-16T14:16:00.000000Z",
               "message" => "some updated message",
               "sha" => "some updated sha"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, commit: commit} do
      conn = put(conn, ~p"/api/commits/#{commit}", commit: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete commit" do
    setup [:create_commit]

    test "deletes chosen commit", %{conn: conn, commit: commit} do
      conn = delete(conn, ~p"/api/commits/#{commit}")
      assert response(conn, 204)

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/commits/#{commit}")
      end
    end
  end

  defp create_commit(_) do
    commit = commit_fixture()
    %{commit: commit}
  end
end
