defmodule JutsuWeb.BookmarkControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.Bookmark

  @create_attrs %{
    "name" => "some-name"
  }
  @update_attrs %{
    "name" => "some-updated-name"
  }
  @invalid_attrs %{"name" => nil}

  setup %{conn: conn} do
    user = user_fixture()
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token}
  end

  describe "index" do
    test "lists bookmarks for a public repository without auth", %{conn: _conn} do
      repository = repository_fixture(%{visibility: :public})
      _bookmark = bookmark_fixture(%{repository_id: repository.id, name: "main"})

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> get(~p"/api/bookmarks?repository_id=#{repository.id}")

      assert %{"data" => [%{"name" => "main"}]} = json_response(conn, 200)
    end

    test "returns 404 for private repository without auth", %{conn: _conn} do
      repository = repository_fixture(%{visibility: :private})
      _bookmark = bookmark_fixture(%{repository_id: repository.id, name: "main"})

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> get(~p"/api/bookmarks?repository_id=#{repository.id}")

      assert json_response(conn, 404)
    end

    test "lists bookmarks for repository with auth", %{conn: conn, user: user} do
      repository = repository_fixture(%{visibility: :private, owner_user_id: user.id})
      _bookmark = bookmark_fixture(%{repository_id: repository.id, name: "main"})

      conn = get(conn, ~p"/api/bookmarks?repository_id=#{repository.id}")
      assert %{"data" => [%{"name" => "main"}]} = json_response(conn, 200)
    end

    test "returns error without repository_id", %{conn: conn} do
      conn = get(conn, ~p"/api/bookmarks")
      assert %{"error" => _} = json_response(conn, 400)
    end
  end

  describe "create bookmark" do
    test "renders bookmark when data is valid", %{conn: conn, user: user} do
      repository = repository_fixture(%{owner_user_id: user.id})
      create_attrs = Map.put(@create_attrs, "repository_id", repository.id)

      conn = post(conn, ~p"/api/bookmarks", create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", get_req_header(conn, "authorization") |> List.first())
        |> get(~p"/api/bookmarks/#{id}")

      assert %{
               "id" => ^id,
               "name" => "some-name"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, user: user} do
      repository = repository_fixture(%{owner_user_id: user.id})
      invalid_attrs = Map.put(@invalid_attrs, "repository_id", repository.id)

      conn = post(conn, ~p"/api/bookmarks", invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update bookmark" do
    setup [:create_bookmark]

    test "renders bookmark when data is valid", %{
      conn: conn,
      bookmark: %Bookmark{id: id} = bookmark,
      token: token
    } do
      conn = patch(conn, ~p"/api/bookmarks/#{bookmark}", @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")
        |> get(~p"/api/bookmarks/#{id}")

      assert %{
               "id" => ^id,
               "name" => "some-updated-name"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, bookmark: bookmark} do
      conn = patch(conn, ~p"/api/bookmarks/#{bookmark}", @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete bookmark" do
    setup [:create_bookmark]

    test "deletes chosen bookmark", %{conn: conn, bookmark: bookmark, token: token} do
      conn = delete(conn, ~p"/api/bookmarks/#{bookmark}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/bookmarks/#{bookmark}")
      end
    end
  end

  defp create_bookmark(%{user: user}) do
    repository = repository_fixture(%{owner_user_id: user.id})
    bookmark = bookmark_fixture(%{repository_id: repository.id})
    %{bookmark: bookmark, repository: repository}
  end
end
