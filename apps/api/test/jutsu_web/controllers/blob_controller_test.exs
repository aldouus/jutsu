defmodule JutsuWeb.BlobControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.Blob

  @create_attrs %{
    size: 120.5,
    sha: "some sha",
    r2_key: "some r2_key"
  }
  @update_attrs %{
    size: 456.7,
    sha: "some updated sha",
    r2_key: "some updated r2_key"
  }
  @invalid_attrs %{size: nil, sha: nil, r2_key: nil}

  setup %{conn: conn} do
    user = user_fixture()
    make_admin(user)
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token}
  end

  describe "index" do
    test "lists all blobs", %{conn: conn} do
      conn = get(conn, ~p"/api/blobs")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create blob" do
    test "renders blob when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/blobs", @create_attrs)
      assert %{"id" => _id, "r2_key" => "some r2_key", "sha" => "some sha", "size" => 120.5} = json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/blobs", @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update blob" do
    setup [:create_blob]

    test "renders blob when data is valid", %{conn: conn, blob: %Blob{id: id} = blob} do
      conn = patch(conn, ~p"/api/blobs/#{blob}", @update_attrs)
      assert %{"id" => ^id, "r2_key" => "some updated r2_key", "sha" => "some updated sha", "size" => 456.7} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, blob: blob} do
      conn = patch(conn, ~p"/api/blobs/#{blob}", @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete blob" do
    setup [:create_blob]

    test "deletes chosen blob", %{conn: conn, blob: blob, token: token} do
      conn = delete(conn, ~p"/api/blobs/#{blob}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/blobs/#{blob}")
      end
    end
  end

  defp create_blob(_) do
    blob = blob_fixture()
    %{blob: blob}
  end
end
