defmodule JutsuWeb.RepositoryControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.ReposFixtures

  alias Jutsu.Repos.Repository

  @create_attrs %{
    name: "some name",
    description: "some description",
    url: "some url",
    visibility: "some visibility"
  }
  @update_attrs %{
    name: "some updated name",
    description: "some updated description",
    url: "some updated url",
    visibility: "some updated visibility"
  }
  @invalid_attrs %{name: nil, description: nil, url: nil, visibility: nil}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all repositories", %{conn: conn} do
      conn = get(conn, ~p"/api/repositories")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create repository" do
    test "renders repository when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/repositories", repository: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/repositories/#{id}")

      assert %{
               "id" => ^id,
               "description" => "some description",
               "name" => "some name",
               "url" => "some url",
               "visibility" => "some visibility"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/repositories", repository: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update repository" do
    setup [:create_repository]

    test "renders repository when data is valid", %{conn: conn, repository: %Repository{id: id} = repository} do
      conn = put(conn, ~p"/api/repositories/#{repository}", repository: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/repositories/#{id}")

      assert %{
               "id" => ^id,
               "description" => "some updated description",
               "name" => "some updated name",
               "url" => "some updated url",
               "visibility" => "some updated visibility"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, repository: repository} do
      conn = put(conn, ~p"/api/repositories/#{repository}", repository: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete repository" do
    setup [:create_repository]

    test "deletes chosen repository", %{conn: conn, repository: repository} do
      conn = delete(conn, ~p"/api/repositories/#{repository}")
      assert response(conn, 204)

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/repositories/#{repository}")
      end
    end
  end

  defp create_repository(_) do
    repository = repository_fixture()
    %{repository: repository}
  end
end
