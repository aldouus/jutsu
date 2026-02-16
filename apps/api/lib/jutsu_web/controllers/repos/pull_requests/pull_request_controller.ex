defmodule JutsuWeb.PullRequestController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.PullRequests.PullRequestSchema
  alias Jutsu.Repos.PullRequests
  alias Jutsu.Repos.PullRequest

  action_fallback JutsuWeb.FallbackController

  tags ["pull_requests"]

  operation :index,
    operation_id: "list_pull_requests",
    summary: "List pull requests",
    parameters: [
      repository_id: [in: :query, description: "Repository ID", schema: %{type: :string}, required: true],
      limit: [
        in: :query,
        description: "Maximum number of results to return (default 50, max 100)",
        schema: %{type: :integer},
        required: false
      ],
      cursor: [
        in: :query,
        description: "Pagination cursor from a previous response's next_cursor",
        schema: %{type: :string},
        required: false
      ]
    ],
    responses: [
      ok: [
        description: "PullRequests",
        content: %{
          "application/json" => [schema: %{type: :array, items: PullRequestSchema.json_schema()}]
        }
      ],
      bad_request: [
        description: "Bad Request",
        content: %{"application/json" => [schema: %{type: :object}]}
      ]
    ]

  def index(conn, params) do
    with repo_id when is_binary(repo_id) <- Map.get(params, "repository_id") do
      conn =
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :read_repository,
          repo_id
        )

      current_user = conn.assigns[:current_user]
      repo = conn.assigns[:authorized_repo]

      %{entries: pull_requests, next_cursor: next} =
        PullRequests.list_visible_to_user(current_user, repo_id, params)

      render(conn, :index,
        pull_requests: pull_requests,
        next_cursor: next,
        current_user: current_user,
        repository: repo
      )
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation :create,
    operation_id: "create_pull_request",
    summary: "Create pull request",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              repository_id: %{type: :string, format: :uuid},
              title: %{type: :string},
              status: %{type: :string},
              source_bookmark_id: %{type: :string, format: :uuid},
              target_bookmark_id: %{type: :string, format: :uuid},
              author_id: %{type: :string, format: :uuid},
              merged_at: %{type: :string, format: :"date-time", nullable: true},
              closed_at: %{type: :string, format: :"date-time", nullable: true}
            },
            required: [:repository_id, :title, :status, :source_bookmark_id, :target_bookmark_id, :author_id]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: PullRequestSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    pull_request_params = Map.get(params, "pull_request", params)

    conn =
      case Map.get(pull_request_params, "repository_id") ||
             Map.get(pull_request_params, :repository_id) do
        repo_id when is_binary(repo_id) ->
          JutsuWeb.Plugs.Authorize.authorize_repo(
            conn,
            :write_repository,
            repo_id
          )

        _ ->
          conn
      end

    with {:ok, %PullRequest{} = pull_request} <- PullRequests.create(pull_request_params) do
      current_user = conn.assigns[:current_user]
      repo = conn.assigns[:authorized_repo]

      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/pull_requests/#{pull_request}")
      |> render(:show, pull_request: pull_request, current_user: current_user, repository: repo)
    end
  end

  operation :show,
    operation_id: "get_pull_request",
    summary: "Get pull request",
    parameters: [
      id: [in: :path, description: "PullRequest ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "PullRequest",
        content: %{"application/json" => [schema: PullRequestSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    pull_request = PullRequests.get!(id)

    conn =
      if pull_request.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :read_repository,
          pull_request.repository_id
        )
      else
        conn
      end

    current_user = conn.assigns[:current_user]
    repo = conn.assigns[:authorized_repo]
    render(conn, :show, pull_request: pull_request, current_user: current_user, repository: repo)
  end

  operation :update,
    operation_id: "update_pull_request",
    summary: "Update pull request",
    parameters: [
      id: [in: :path, description: "PullRequest ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              title: %{type: :string},
              status: %{type: :string},
              merged_at: %{type: :string, format: :"date-time", nullable: true},
              closed_at: %{type: :string, format: :"date-time", nullable: true}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "PullRequest",
        content: %{"application/json" => [schema: PullRequestSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    pull_request = PullRequests.get!(id)

    conn =
      if pull_request.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :write_repository,
          pull_request.repository_id
        )
      else
        conn
      end

    pull_request_params = params |> Map.get("pull_request", params) |> Map.delete("id")

    with {:ok, %PullRequest{} = pull_request} <-
           PullRequests.update(pull_request, pull_request_params) do
      current_user = conn.assigns[:current_user]
      repo = conn.assigns[:authorized_repo]
      render(conn, :show, pull_request: pull_request, current_user: current_user, repository: repo)
    end
  end

  operation :delete,
    operation_id: "delete_pull_request",
    summary: "Delete pull request",
    parameters: [
      id: [in: :path, description: "PullRequest ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    pull_request = PullRequests.get!(id)

    conn =
      if pull_request.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :write_repository,
          pull_request.repository_id
        )
      else
        conn
      end

    with {:ok, %PullRequest{}} <- PullRequests.delete(pull_request) do
      send_resp(conn, :no_content, "")
    end
  end

  operation :merge,
    operation_id: "merge_pull_request",
    summary: "Merge a pull request",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "PullRequest ID", schema: %{type: :string, format: :uuid}, required: true]
    ],
    request_body: [
      required: false,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              strategy: %{
                type: :string,
                enum: ["merge", "rebase", "squash"],
                default: "merge",
                description: "Merge strategy: 'merge' creates a merge commit, 'rebase' replays commits linearly, 'squash' combines all changes into one commit"
              }
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Pull request merged",
        content: %{"application/json" => [schema: PullRequestSchema.json_schema()]}
      ],
      conflict: [
        description: "Already merged",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                error: %{type: :string}
              }
            }
          ]
        }
      ],
      unprocessable_entity: [
        description: "Cannot merge (not open or merge conflict)",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                error: %{type: :string}
              }
            }
          ]
        }
      ]
    ]

  def merge(conn, %{"id" => id} = params) do
    pull_request = PullRequests.get!(id)
    current_user = conn.assigns[:current_user]

    conn =
      if pull_request.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :merge_pull_request,
          pull_request.repository_id
        )
      else
        conn
      end

    strategy = parse_merge_strategy(params)

    repo = conn.assigns[:authorized_repo]

    case PullRequests.merge(pull_request, current_user, strategy: strategy) do
      {:ok, %PullRequest{} = merged_pr} ->
        render(conn, :show, pull_request: merged_pr, current_user: current_user, repository: repo)

      {:error, :already_merged} ->
        conn
        |> put_status(:conflict)
        |> json(%{error: "pull request already merged"})

      {:error, :pr_not_open} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "pull request is not open"})

      {:error, {:merge_conflict, _}} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "merge conflict"})

      {:error, {:cherry_pick_conflict, _}} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "rebase conflict"})

      {:error, reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "merge failed: #{inspect(reason)}"})
    end
  end

  operation :commits,
    operation_id: "list_pull_request_commits",
    summary: "List commits in a pull request",
    description: "Returns commits between the target and source branches. Each commit includes both the git SHA (commit_id/revision) and the JJ change_id if available. The change_id is a stable identifier that persists across commit amendments, while the SHA changes with every edit.",
    parameters: [
      id: [in: :path, description: "PullRequest ID", schema: %{type: :string, format: :uuid}, required: true]
    ],
    responses: [
      ok: [
        description: "List of commits",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                commits: %{
                  type: :array,
                  items: %{
                    type: :object,
                    properties: %{
                      sha: %{type: :string, description: "Git commit hash (revision) - changes when commit is amended"},
                      change_id: %{type: :string, nullable: true, description: "JJ change ID (stable) - persists across amendments"},
                      message: %{type: :string},
                      author_name: %{type: :string},
                      author_email: %{type: :string},
                      authored_at: %{type: :string, format: :"date-time"}
                    }
                  }
                }
              }
            }
          ]
        }
      ]
    ]

  def commits(conn, %{"id" => id}) do
    pull_request = PullRequests.get!(id)

    conn =
      if pull_request.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :read_repository,
          pull_request.repository_id
        )
      else
        conn
      end

    case PullRequests.list_pr_commits(pull_request) do
      {:ok, commits} ->
        json(conn, %{commits: commits})

      {:error, reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "failed to list commits: #{inspect(reason)}"})
    end
  end

  operation :files,
    operation_id: "list_pull_request_files",
    summary: "List changed files in a pull request",
    parameters: [
      id: [in: :path, description: "PullRequest ID", schema: %{type: :string, format: :uuid}, required: true]
    ],
    responses: [
      ok: [
        description: "List of changed files",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                files: %{
                  type: :array,
                  items: %{
                    type: :object,
                    properties: %{
                      path: %{type: :string},
                      status: %{type: :string, enum: ["added", "modified", "deleted", "renamed"]}
                    }
                  }
                }
              }
            }
          ]
        }
      ]
    ]

  def files(conn, %{"id" => id}) do
    pull_request = PullRequests.get!(id)

    conn =
      if pull_request.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :read_repository,
          pull_request.repository_id
        )
      else
        conn
      end

    case PullRequests.list_pr_files(pull_request) do
      {:ok, files} ->
        json(conn, %{files: files})

      {:error, reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "failed to list files: #{inspect(reason)}"})
    end
  end

  operation :file_diff,
    operation_id: "get_pull_request_file_diff",
    summary: "Get diff for a specific file in a pull request",
    parameters: [
      id: [in: :path, description: "PullRequest ID", schema: %{type: :string, format: :uuid}, required: true],
      path: [in: :query, description: "File path", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "File diff",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                path: %{type: :string},
                old_content: %{type: :string},
                new_content: %{type: :string}
              }
            }
          ]
        }
      ]
    ]

  def file_diff(conn, %{"id" => id, "path" => file_path}) do
    pull_request = PullRequests.get!(id)

    conn =
      if pull_request.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :read_repository,
          pull_request.repository_id
        )
      else
        conn
      end

    case PullRequests.get_pr_file_diff(pull_request, file_path) do
      {:ok, diff} ->
        json(conn, diff)

      {:error, reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "failed to get diff: #{inspect(reason)}"})
    end
  end

  defp parse_merge_strategy(%{"strategy" => "rebase"}), do: :rebase
  defp parse_merge_strategy(%{"strategy" => "squash"}), do: :squash
  defp parse_merge_strategy(_), do: :merge
end
