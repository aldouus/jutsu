defmodule JutsuWeb.CommitParentControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.ReposFixtures

  alias Jutsu.Repos.CommitParent

  @create_attrs %{

  }
  @update_attrs %{

  }
  @invalid_attrs %{}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all commit_parents", %{conn: conn} do
      conn = get(conn, ~p"/api/commit_parents")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create commit_parent" do
    test "renders commit_parent when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/commit_parents", commit_parent: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/commit_parents/#{id}")

      assert %{
               "id" => ^id
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/commit_parents", commit_parent: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update commit_parent" do
    setup [:create_commit_parent]

    test "renders commit_parent when data is valid", %{conn: conn, commit_parent: %CommitParent{id: id} = commit_parent} do
      conn = put(conn, ~p"/api/commit_parents/#{commit_parent}", commit_parent: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/commit_parents/#{id}")

      assert %{
               "id" => ^id
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, commit_parent: commit_parent} do
      conn = put(conn, ~p"/api/commit_parents/#{commit_parent}", commit_parent: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete commit_parent" do
    setup [:create_commit_parent]

    test "deletes chosen commit_parent", %{conn: conn, commit_parent: commit_parent} do
      conn = delete(conn, ~p"/api/commit_parents/#{commit_parent}")
      assert response(conn, 204)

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
