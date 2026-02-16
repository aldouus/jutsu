defmodule JutsuWeb.RepositoryControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.Repository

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
    test "lists all repositories", %{conn: conn} do
      conn = get(conn, ~p"/api/repositories")
      assert json_response(conn, 200)["data"] != nil
    end
  end

  describe "create repository" do
    test "renders repository when data is valid", %{conn: conn, user: user} do
      create_attrs = %{
        name: "my-new-repo",
        description: "some description",
        visibility: "public",
        url: "#{user.username}/my-new-repo",
        owner_user_id: user.id
      }

      conn = post(conn, ~p"/api/repositories", create_attrs)
      assert %{"id" => _id, "name" => "my-new-repo", "visibility" => "public"} = json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      invalid_attrs = %{name: nil, description: nil, visibility: nil}
      conn = post(conn, ~p"/api/repositories", invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update repository" do
    test "renders repository when data is valid", %{conn: conn, repository: %Repository{id: id} = repository} do
      update_attrs = %{description: "some updated description", visibility: "public"}
      conn = patch(conn, ~p"/api/repositories/#{repository}", update_attrs)
      assert %{"id" => ^id, "description" => "some updated description"} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, repository: repository} do
      conn = patch(conn, ~p"/api/repositories/#{repository}", %{name: nil, visibility: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete repository" do
    test "deletes chosen repository", %{conn: conn, repository: repository, token: token} do
      conn = delete(conn, ~p"/api/repositories/#{repository}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/repositories/#{repository}")
      end
    end
  end
end
