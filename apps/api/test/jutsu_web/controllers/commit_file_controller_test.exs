defmodule JutsuWeb.CommitFileControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.ReposFixtures

  alias Jutsu.Repos.CommitFile

  @create_attrs %{

  }
  @update_attrs %{

  }
  @invalid_attrs %{}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all commit_files", %{conn: conn} do
      conn = get(conn, ~p"/api/commit_files")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create commit_file" do
    test "renders commit_file when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/commit_files", commit_file: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/commit_files/#{id}")

      assert %{
               "id" => ^id
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/commit_files", commit_file: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update commit_file" do
    setup [:create_commit_file]

    test "renders commit_file when data is valid", %{conn: conn, commit_file: %CommitFile{id: id} = commit_file} do
      conn = put(conn, ~p"/api/commit_files/#{commit_file}", commit_file: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/commit_files/#{id}")

      assert %{
               "id" => ^id
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, commit_file: commit_file} do
      conn = put(conn, ~p"/api/commit_files/#{commit_file}", commit_file: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete commit_file" do
    setup [:create_commit_file]

    test "deletes chosen commit_file", %{conn: conn, commit_file: commit_file} do
      conn = delete(conn, ~p"/api/commit_files/#{commit_file}")
      assert response(conn, 204)

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/commit_files/#{commit_file}")
      end
    end
  end

  defp create_commit_file(_) do
    commit_file = commit_file_fixture()
    %{commit_file: commit_file}
  end
end
