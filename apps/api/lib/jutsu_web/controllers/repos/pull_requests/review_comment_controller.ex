defmodule JutsuWeb.ReviewCommentController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.PullRequests.ReviewCommentSchema
  alias Jutsu.Repos.PullRequests
  alias Jutsu.Repos.ReviewComment

  action_fallback JutsuWeb.FallbackController

  tags ["review_comments"]

  operation :index,
    operation_id: "list_review_comments",
    summary: "List review comments for a pull request",
    parameters: [
      pull_request_id: [
        in: :query,
        description: "Pull Request ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ],
      limit: [in: :query, description: "Number of results", schema: %{type: :integer}],
      cursor: [in: :query, description: "Pagination cursor", schema: %{type: :string}]
    ],
    responses: [
      ok: [
        description: "ReviewComments",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                entries: %{type: :array, items: ReviewCommentSchema.json_schema()},
                next_cursor: %{type: :string}
              }
            }
          ]
        }
      ]
    ]

  def index(conn, %{"pull_request_id" => pr_id} = params) do
    pr = PullRequests.get!(pr_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, pr.repository_id, fn conn, repo ->
      current_user = conn.assigns[:current_user]
      page = PullRequests.list_comments_by_pull_request_paginated(pr_id, params)

      render(conn, :index,
        review_comments: page.entries,
        next_cursor: page.next_cursor,
        current_user: current_user,
        repository: repo
      )
    end)
  end

  operation :create,
    operation_id: "create_review_comment",
    summary: "Create a review comment",
    description:
      "Create a line-level comment on a pull request. You can reference the commit by either commit_sha (git revision, changes with amendments) or change_id (JJ stable ID, persists across amendments).",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              pull_request_id: %{type: :string, format: :uuid},
              review_id: %{type: :string, format: :uuid},
              body: %{type: :string},
              file_path: %{type: :string},
              line_number: %{type: :integer},
              commit_sha: %{
                type: :string,
                description: "Git commit hash (revision) - changes when commit is amended"
              },
              change_id: %{
                type: :string,
                description: "JJ change ID (stable) - persists across amendments"
              }
            },
            required: [:pull_request_id, :body]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: ReviewCommentSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    comment_params = Map.get(params, "review_comment", params)
    current_user = conn.assigns[:current_user]

    pr_id =
      Map.get(comment_params, "pull_request_id") || Map.get(comment_params, :pull_request_id)

    case pr_id do
      id when is_binary(id) ->
        pr = PullRequests.get!(id)

        JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, pr.repository_id, fn conn,
                                                                                        repo ->
          comment_params = Map.put(comment_params, "author_id", current_user.id)

          with {:ok, %ReviewComment{} = review_comment} <-
                 PullRequests.create_comment(comment_params) do
            conn
            |> put_status(:created)
            |> put_resp_header("location", ~p"/api/review_comments/#{review_comment}")
            |> render(:show,
              review_comment: review_comment,
              current_user: current_user,
              repository: repo
            )
          end
        end)

      _ ->
        conn |> put_status(:bad_request) |> json(%{error: "pull_request_id is required"})
    end
  end

  operation :show,
    operation_id: "get_review_comment",
    summary: "Get a review comment",
    parameters: [
      id: [in: :path, description: "ReviewComment ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "ReviewComment",
        content: %{"application/json" => [schema: ReviewCommentSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    review_comment = PullRequests.get_comment!(id)
    pr = PullRequests.get!(review_comment.pull_request_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, pr.repository_id, fn conn, repo ->
      current_user = conn.assigns[:current_user]

      render(conn, :show,
        review_comment: review_comment,
        current_user: current_user,
        repository: repo
      )
    end)
  end

  operation :update,
    operation_id: "update_review_comment",
    summary: "Update a review comment",
    parameters: [
      id: [in: :path, description: "ReviewComment ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              body: %{type: :string}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "ReviewComment",
        content: %{"application/json" => [schema: ReviewCommentSchema.json_schema()]}
      ],
      forbidden: [description: "Forbidden"]
    ]

  def update(conn, %{"id" => id} = params) do
    review_comment = PullRequests.get_comment!(id)
    current_user = conn.assigns[:current_user]
    pr = PullRequests.get!(review_comment.pull_request_id)
    repo = Jutsu.Repos.get_repository!(pr.repository_id)
    target = %{comment: review_comment, repo_id: repo.id}

    with :ok <-
           Bodyguard.permit(
             JutsuWeb.Policies.ReviewCommentPolicy,
             :update_comment,
             current_user,
             target
           ) do
      comment_params =
        params
        |> Map.get("review_comment", params)
        |> Map.delete("id")
        |> Map.take(["body"])

      with {:ok, %ReviewComment{} = updated_comment} <-
             PullRequests.update_comment(review_comment, comment_params) do
        render(conn, :show,
          review_comment: updated_comment,
          current_user: current_user,
          repository: repo
        )
      end
    end
  end

  operation :delete,
    operation_id: "delete_review_comment",
    summary: "Delete a review comment",
    parameters: [
      id: [in: :path, description: "ReviewComment ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"],
      forbidden: [description: "Forbidden"]
    ]

  def delete(conn, %{"id" => id}) do
    review_comment = PullRequests.get_comment!(id)
    current_user = conn.assigns[:current_user]
    pr = PullRequests.get!(review_comment.pull_request_id)
    target = %{comment: review_comment, repo_id: pr.repository_id}

    with :ok <-
           Bodyguard.permit(
             JutsuWeb.Policies.ReviewCommentPolicy,
             :delete_comment,
             current_user,
             target
           ) do
      with {:ok, %ReviewComment{}} <- PullRequests.delete_comment(review_comment) do
        send_resp(conn, :no_content, "")
      end
    end
  end
end
