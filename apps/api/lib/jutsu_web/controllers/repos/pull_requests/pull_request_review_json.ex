defmodule JutsuWeb.PullRequestReviewJSON do
  alias Jutsu.Repos.PullRequestReview

  @doc """
  Renders a list of pull_request_reviews.
  """
  def index(%{pull_request_reviews: pull_request_reviews}) do
    %{data: for(pull_request_review <- pull_request_reviews, do: data(pull_request_review))}
  end

  @doc """
  Renders a single pull_request_review.
  """
  def show(%{pull_request_review: pull_request_review}) do
    %{data: data(pull_request_review)}
  end

  defp data(%PullRequestReview{} = pull_request_review) do
    %{
      id: pull_request_review.id,
      state: pull_request_review.state
    }
  end
end
