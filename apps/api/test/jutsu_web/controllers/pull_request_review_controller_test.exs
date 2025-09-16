defmodule JutsuWeb.PullRequestReviewControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.ReposFixtures

  alias Jutsu.Repos.PullRequestReview

  @create_attrs %{
    state: "some state"
  }
  @update_attrs %{
    state: "some updated state"
  }
  @invalid_attrs %{state: nil}

  setup %{conn: conn} do
    {:ok, conn: put_req_header(conn, "accept", "application/json")}
  end

  describe "index" do
    test "lists all pull_request_reviews", %{conn: conn} do
      conn = get(conn, ~p"/api/pull_request_reviews")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create pull_request_review" do
    test "renders pull_request_review when data is valid", %{conn: conn} do
      conn = post(conn, ~p"/api/pull_request_reviews", pull_request_review: @create_attrs)
      assert %{"id" => id} = json_response(conn, 201)["data"]

      conn = get(conn, ~p"/api/pull_request_reviews/#{id}")

      assert %{
               "id" => ^id,
               "state" => "some state"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn} do
      conn = post(conn, ~p"/api/pull_request_reviews", pull_request_review: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update pull_request_review" do
    setup [:create_pull_request_review]

    test "renders pull_request_review when data is valid", %{conn: conn, pull_request_review: %PullRequestReview{id: id} = pull_request_review} do
      conn = put(conn, ~p"/api/pull_request_reviews/#{pull_request_review}", pull_request_review: @update_attrs)
      assert %{"id" => ^id} = json_response(conn, 200)["data"]

      conn = get(conn, ~p"/api/pull_request_reviews/#{id}")

      assert %{
               "id" => ^id,
               "state" => "some updated state"
             } = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, pull_request_review: pull_request_review} do
      conn = put(conn, ~p"/api/pull_request_reviews/#{pull_request_review}", pull_request_review: @invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete pull_request_review" do
    setup [:create_pull_request_review]

    test "deletes chosen pull_request_review", %{conn: conn, pull_request_review: pull_request_review} do
      conn = delete(conn, ~p"/api/pull_request_reviews/#{pull_request_review}")
      assert response(conn, 204)

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/pull_request_reviews/#{pull_request_review}")
      end
    end
  end

  defp create_pull_request_review(_) do
    pull_request_review = pull_request_review_fixture()
    %{pull_request_review: pull_request_review}
  end
end
