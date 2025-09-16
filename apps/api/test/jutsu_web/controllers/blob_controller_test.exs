defmodule JutsuWeb.BlobControllerTest do
  use JutsuWeb.ConnCase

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
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all blobs", %{conn: conn} do
      conn = get(conn, ~p"/api/blobs")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create blob" do
    test "renders blob when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/blobs", blob: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/blobs/#{id}")

      assert %{
               "id" => ^id,
               "r2_key" => "some r2_key",
               "sha" => "some sha",
               "size" => 120.5
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/blobs", blob: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update blob" do
    setup [:create_blob]

    test "renders blob when data is valid", %{conn: conn, blob: %Blob{id: id} = blob} do
      conn = put(conn, ~p"/api/blobs/#{blob}", blob: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/blobs/#{id}")

      assert %{
               "id" => ^id,
               "r2_key" => "some updated r2_key",
               "sha" => "some updated sha",
               "size" => 456.7
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, blob: blob} do
      conn = put(conn, ~p"/api/blobs/#{blob}", blob: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete blob" do
    setup [:create_blob]

    test "deletes chosen blob", %{conn: conn, blob: blob} do
      conn = delete(conn, ~p"/api/blobs/#{blob}")
      assert response(conn, 204)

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
