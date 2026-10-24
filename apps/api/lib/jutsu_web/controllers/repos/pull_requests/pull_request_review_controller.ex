defmodule JutsuWeb.PullRequestReviewController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.PullRequests.PullRequestReviewSchema
  alias Jutsu.Repos.PullRequests
  alias Jutsu.Repos.PullRequestReview

  action_fallback JutsuWeb.FallbackController

  tags ["pull_request_reviews"]

  operation :index,
    operation_id: "list_pull_request_reviews",
    summary: "List pull request reviews",
    responses: [
      ok: [
        description: "PullRequestReviews",
        content: %{
          "application/json" => [
            schema: %{type: :array, items: PullRequestReviewSchema.json_schema()}
          ]
        }
      ]
    ]

  def index(conn, _params) do
    conn =
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :admin_only,
        policy: JutsuWeb.Policies.UserPolicy
      )

    pull_request_reviews = PullRequests.list_reviews()
    render(conn, :index, pull_request_reviews: pull_request_reviews)
  end

  operation :create,
    operation_id: "create_pull_request_review",
    summary: "Create pull request review",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              pull_request_id: %{type: :string, format: :uuid},
              state: %{type: :string}
            },
            required: [:pull_request_id, :state]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: PullRequestReviewSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    pull_request_review_params = Map.get(params, "pull_request_review", params)

    pr_id =
      Map.get(pull_request_review_params, "pull_request_id") ||
        Map.get(pull_request_review_params, :pull_request_id)

    with pr_id when is_binary(pr_id) <- pr_id,
         pr <- PullRequests.get!(pr_id) do
      JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, pr.repository_id, fn conn,
                                                                                       _repo ->
        with {:ok, %PullRequestReview{} = pull_request_review} <-
               PullRequests.create_review(pull_request_review_params) do
          conn
          |> put_status(:created)
          |> put_resp_header("location", ~p"/api/pull_request_reviews/#{pull_request_review}")
          |> render(:show, pull_request_review: pull_request_review)
        end
      end)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "pull_request_id is required"})
    end
  end

  operation :show,
    operation_id: "get_pull_request_review",
    summary: "Get pull request review",
    parameters: [
      id: [
        in: :path,
        description: "PullRequestReview ID",
        schema: %{type: :string},
        required: true
      ]
    ],
    responses: [
      ok: [
        description: "PullRequestReview",
        content: %{"application/json" => [schema: PullRequestReviewSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    pull_request_review = PullRequests.get_review!(id)
    pr = PullRequests.get!(pull_request_review.pull_request_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, pr.repository_id, fn conn, _repo ->
      render(conn, :show, pull_request_review: pull_request_review)
    end)
  end

  operation :update,
    operation_id: "update_pull_request_review",
    summary: "Update pull request review",
    parameters: [
      id: [
        in: :path,
        description: "PullRequestReview ID",
        schema: %{type: :string},
        required: true
      ]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              state: %{type: :string}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "PullRequestReview",
        content: %{"application/json" => [schema: PullRequestReviewSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    pull_request_review = PullRequests.get_review!(id)
    pr = PullRequests.get!(pull_request_review.pull_request_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, pr.repository_id, fn conn,
                                                                                     _repo ->
      pull_request_review_params =
        params |> Map.get("pull_request_review", params) |> Map.delete("id")

      with {:ok, %PullRequestReview{} = pull_request_review} <-
             PullRequests.update_review(pull_request_review, pull_request_review_params) do
        render(conn, :show, pull_request_review: pull_request_review)
      end
    end)
  end

  operation :delete,
    operation_id: "delete_pull_request_review",
    summary: "Delete pull request review",
    parameters: [
      id: [
        in: :path,
        description: "PullRequestReview ID",
        schema: %{type: :string},
        required: true
      ]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    pull_request_review = PullRequests.get_review!(id)
    pr = PullRequests.get!(pull_request_review.pull_request_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, pr.repository_id, fn conn,
                                                                                     _repo ->
      with {:ok, %PullRequestReview{}} <- PullRequests.delete_review(pull_request_review) do
        send_resp(conn, :no_content, "")
      end
    end)
  end
end
