defmodule JutsuWeb.PullRequestReviewControllerTest do
  use JutsuWeb.ConnCase

  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  alias Jutsu.Repos.PullRequestReview

  setup %{conn: conn} do
    user = user_fixture()
    make_admin(user)
    {:ok, _user, token, _refresh} = JutsuWeb.Auth.Guardian.create_tokens(user)
    repository = repository_fixture(%{owner_user_id: user.id})
    pull_request = pull_request_fixture(%{repository_id: repository.id, author_id: user.id})

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("content-type", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    {:ok, conn: conn, user: user, token: token, repository: repository, pull_request: pull_request}
  end

  describe "index" do
    test "lists all pull_request_reviews", %{conn: conn} do
      conn = get(conn, ~p"/api/pull_request_reviews")
      assert json_response(conn, 200)["data"] == []
    end
  end

  describe "create pull_request_review" do
    test "renders pull_request_review when data is valid", %{conn: conn, pull_request: pr} do
      create_attrs = %{pull_request_id: pr.id, state: "commented"}
      conn = post(conn, ~p"/api/pull_request_reviews", create_attrs)
      assert %{"id" => _id, "state" => "commented"} = json_response(conn, 201)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, pull_request: pr} do
      invalid_attrs = %{pull_request_id: pr.id, state: nil}
      conn = post(conn, ~p"/api/pull_request_reviews", invalid_attrs)
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "update pull_request_review" do
    setup %{pull_request: pr} do
      review = pull_request_review_fixture(%{pull_request_id: pr.id})
      %{pull_request_review: review}
    end

    test "renders pull_request_review when data is valid", %{
      conn: conn,
      pull_request_review: %PullRequestReview{id: id} = review
    } do
      conn = patch(conn, ~p"/api/pull_request_reviews/#{review}", %{state: "approved"})
      assert %{"id" => ^id, "state" => "approved"} = json_response(conn, 200)["data"]
    end

    test "renders errors when data is invalid", %{conn: conn, pull_request_review: review} do
      conn = patch(conn, ~p"/api/pull_request_reviews/#{review}", %{state: nil})
      assert json_response(conn, 422)["errors"] != %{}
    end
  end

  describe "delete pull_request_review" do
    setup %{pull_request: pr} do
      review = pull_request_review_fixture(%{pull_request_id: pr.id})
      %{pull_request_review: review}
    end

    test "deletes chosen pull_request_review", %{conn: conn, pull_request_review: review, token: token} do
      conn = delete(conn, ~p"/api/pull_request_reviews/#{review}")
      assert response(conn, 204)

      conn =
        build_conn()
        |> put_req_header("accept", "application/json")
        |> put_req_header("authorization", "Bearer #{token}")

      assert_error_sent 404, fn ->
        get(conn, ~p"/api/pull_request_reviews/#{review}")
      end
    end
  end
end
