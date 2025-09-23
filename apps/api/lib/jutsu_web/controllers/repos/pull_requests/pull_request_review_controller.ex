defmodule JutsuWeb.PullRequestReviewController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.PullRequestReview

  action_fallback JutsuWeb.FallbackController

  tags(["pull_request_reviews"])

  operation(:index,
    summary: "List pull request reviews",
    responses: %{
      200 => Operation.response("PullRequestReviews", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, _params) do
    conn =
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :admin_only,
        policy: JutsuWeb.Policies.UserPolicy
      )

    pull_request_reviews = Repos.list_pull_request_reviews()
    render(conn, :index, pull_request_reviews: pull_request_reviews)
  end

  operation(:create,
    summary: "Create pull request review",
    request_body:
      Operation.request_body("PullRequestReview", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    pull_request_review_params = Map.get(params, "pull_request_review", params)

    conn =
      case Map.get(pull_request_review_params, "pull_request_id") ||
             Map.get(pull_request_review_params, :pull_request_id) do
        pr_id when is_binary(pr_id) ->
          pr = Repos.get_pull_request!(pr_id)
          JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, pr.repository_id)

        _ ->
          conn
      end

    with {:ok, %PullRequestReview{} = pull_request_review} <-
           Repos.create_pull_request_review(pull_request_review_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/pull_request_reviews/#{pull_request_review}")
      |> render(:show, pull_request_review: pull_request_review)
    end
  end

  operation(:show,
    summary: "Get pull request review",
    parameters: [
      id: [in: :path, description: "PullRequestReview ID", type: :string, required: true]
    ],
    responses: %{
      200 => Operation.response("PullRequestReview", "application/json", %Schema{type: :object})
    }
  )

  def show(conn, %{"id" => id}) do
    pull_request_review = Repos.get_pull_request_review!(id)

    conn =
      if pull_request_review.pull_request_id do
        pr = Repos.get_pull_request!(pull_request_review.pull_request_id)
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :read_repository, pr.repository_id)
      else
        conn
      end

    render(conn, :show, pull_request_review: pull_request_review)
  end

  operation(:update,
    summary: "Update pull request review",
    parameters: [
      id: [in: :path, description: "PullRequestReview ID", type: :string, required: true]
    ],
    request_body:
      Operation.request_body("PullRequestReview", "application/json", %Schema{type: :object}),
    responses: %{
      200 => Operation.response("PullRequestReview", "application/json", %Schema{type: :object})
    }
  )

  def update(conn, %{"id" => id} = params) do
    pull_request_review = Repos.get_pull_request_review!(id)

    conn =
      if pull_request_review.pull_request_id do
        pr = Repos.get_pull_request!(pull_request_review.pull_request_id)
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, pr.repository_id)
      else
        conn
      end

    pull_request_review_params =
      params |> Map.get("pull_request_review", params) |> Map.delete("id")

    with {:ok, %PullRequestReview{} = pull_request_review} <-
           Repos.update_pull_request_review(pull_request_review, pull_request_review_params) do
      render(conn, :show, pull_request_review: pull_request_review)
    end
  end

  operation(:delete,
    summary: "Delete pull request review",
    parameters: [
      id: [in: :path, description: "PullRequestReview ID", type: :string, required: true]
    ],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    pull_request_review = Repos.get_pull_request_review!(id)

    conn =
      if pull_request_review.pull_request_id do
        pr = Repos.get_pull_request!(pull_request_review.pull_request_id)
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, pr.repository_id)
      else
        conn
      end

    with {:ok, %PullRequestReview{}} <- Repos.delete_pull_request_review(pull_request_review) do
      send_resp(conn, :no_content, "")
    end
  end
end
