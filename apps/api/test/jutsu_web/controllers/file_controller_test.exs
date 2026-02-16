defmodule JutsuWeb.FileControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.File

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
    test "lists all files", %{conn: conn, repository: repo} do
      conn = get(conn, ~p"/api/files?repository_id=#{repo.id}")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create file" do
    test "renders file when data is valid", %{conn: conn, repository: repo} do
      create_attrs = %{repository_id: repo.id, path: "some path"}
      conn = post(conn, ~p"/api/files", create_attrs)
      assert %{"id" => _id, "path" => "some path"} = json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, repository: repo} do
      invalid_attrs = %{repository_id: repo.id, path: nil}
      conn = post(conn, ~p"/api/files", invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update file" do
    setup %{repository: repo} do
      test_file = file_fixture(%{repository_id: repo.id})
      %{test_file: test_file}
    end

    test "renders file when data is valid", %{conn: conn, test_file: %File{id: id} = test_file} do
      conn = patch(conn, ~p"/api/files/#{test_file}", %{path: "some updated path"})
      assert %{"id" => ^id, "path" => "some updated path"} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, test_file: test_file} do
      conn = patch(conn, ~p"/api/files/#{test_file}", %{path: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete file" do
    setup %{repository: repo} do
      test_file = file_fixture(%{repository_id: repo.id})
      %{test_file: test_file}
    end

    test "deletes chosen file", %{conn: conn, test_file: test_file, token: token} do
      conn = delete(conn, ~p"/api/files/#{test_file}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/files/#{test_file}")
      end
    end
  end
end
