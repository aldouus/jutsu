defmodule JutsuWeb.PullRequestReviewController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.PullRequestReview

  action_fallback JutsuWeb.FallbackController

  def index(conn, _params) do
    pull_request_reviews = Repos.list_pull_request_reviews()
    render(conn, :index, pull_request_reviews: pull_request_reviews)
  end

  def create(conn, params) do
    pull_request_review_params = Map.get(params, "pull_request_review", params)

    with {:ok, %PullRequestReview{} = pull_request_review} <-
           Repos.create_pull_request_review(pull_request_review_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/pull_request_reviews/#{pull_request_review}")
      |> render(:show, pull_request_review: pull_request_review)
    end
  end

  def show(conn, %{"id" => id}) do
    pull_request_review = Repos.get_pull_request_review!(id)
    render(conn, :show, pull_request_review: pull_request_review)
  end

  def update(conn, %{"id" => id} = params) do
    pull_request_review = Repos.get_pull_request_review!(id)

    pull_request_review_params =
      params |> Map.get("pull_request_review", params) |> Map.delete("id")

    with {:ok, %PullRequestReview{} = pull_request_review} <-
           Repos.update_pull_request_review(pull_request_review, pull_request_review_params) do
      render(conn, :show, pull_request_review: pull_request_review)
    end
  end

  def delete(conn, %{"id" => id}) do
    pull_request_review = Repos.get_pull_request_review!(id)

    with {:ok, %PullRequestReview{}} <- Repos.delete_pull_request_review(pull_request_review) do
      send_resp(conn, :no_content, "")
    end
  end
end
