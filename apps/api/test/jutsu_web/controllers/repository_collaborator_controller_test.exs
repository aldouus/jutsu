defmodule JutsuWeb.RepositoryCollaboratorControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.ReposFixtures

  alias Jutsu.Repos.RepositoryCollaborator

  @create_attrs %{
    subject_type: "some subject_type",
    subject_id: "7488a646-e31f-11e4-aace-600308960662",
    granted_at: ~U[2025-09-15 14:13:00.000000Z]
  }
  @update_attrs %{
    subject_type: "some updated subject_type",
    subject_id: "7488a646-e31f-11e4-aace-600308960668",
    granted_at: ~U[2025-09-16 14:13:00.000000Z]
  }
  @invalid_attrs %{subject_type: nil, subject_id: nil, granted_at: nil}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all repository_collaborators", %{conn: conn} do
      conn = get(conn, ~p"/api/repository_collaborators")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create repository_collaborator" do
    test "renders repository_collaborator when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/repository_collaborators", repository_collaborator: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/repository_collaborators/#{id}")

      assert %{
               "id" => ^id,
               "granted_at" => "2025-09-15T14:13:00.000000Z",
               "subject_id" => "7488a646-e31f-11e4-aace-600308960662",
               "subject_type" => "some subject_type"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/repository_collaborators", repository_collaborator: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update repository_collaborator" do
    setup [:create_repository_collaborator]

    test "renders repository_collaborator when data is valid", %{conn: conn, repository_collaborator: %RepositoryCollaborator{id: id} = repository_collaborator} do
      conn = put(conn, ~p"/api/repository_collaborators/#{repository_collaborator}", repository_collaborator: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/repository_collaborators/#{id}")

      assert %{
               "id" => ^id,
               "granted_at" => "2025-09-16T14:13:00.000000Z",
               "subject_id" => "7488a646-e31f-11e4-aace-600308960668",
               "subject_type" => "some updated subject_type"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, repository_collaborator: repository_collaborator} do
      conn = put(conn, ~p"/api/repository_collaborators/#{repository_collaborator}", repository_collaborator: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete repository_collaborator" do
    setup [:create_repository_collaborator]

    test "deletes chosen repository_collaborator", %{conn: conn, repository_collaborator: repository_collaborator} do
      conn = delete(conn, ~p"/api/repository_collaborators/#{repository_collaborator}")
      assert response(conn, 204)

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/repository_collaborators/#{repository_collaborator}")
      end
    end
  end

  defp create_repository_collaborator(_) do
    repository_collaborator = repository_collaborator_fixture()
    %{repository_collaborator: repository_collaborator}
  end
end
