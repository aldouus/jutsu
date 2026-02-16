defmodule JutsuWeb.IssueController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.Issues.IssueSchema
  alias Jutsu.Repos.Issues
  alias Jutsu.Repos.Issue

  action_fallback JutsuWeb.FallbackController

  tags ["issues"]

  operation :index,
    operation_id: "list_issues",
    summary: "List issues",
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
        description: "Issues",
        content: %{
          "application/json" => [schema: %{type: :array, items: IssueSchema.json_schema()}]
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

      %{entries: issues, next_cursor: next} =
        Issues.list_visible_to_user(current_user, repo_id, params)

      render(conn, :index, issues: issues, next_cursor: next, current_user: current_user, repository: repo)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation :create,
    operation_id: "create_issue",
    summary: "Create issue",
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
              closed_at: %{type: :string, format: :"date-time", nullable: true}
            },
            required: [:repository_id, :title, :status]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: IssueSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    issue_params = Map.get(params, "issue", params)

    conn =
      case Map.get(issue_params, "repository_id") || Map.get(issue_params, :repository_id) do
        repo_id when is_binary(repo_id) ->
          JutsuWeb.Plugs.Authorize.authorize_repo(
            conn,
            :write_repository,
            repo_id
          )

        _ ->
          conn
      end

    current_user = conn.assigns[:current_user]
    repo = conn.assigns[:authorized_repo]

    issue_params =
      if current_user do
        Map.put_new(issue_params, "author_id", current_user.id)
      else
        issue_params
      end

    with {:ok, %Issue{} = issue} <- Issues.create(issue_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/issues/#{issue}")
      |> render(:show, issue: issue, current_user: current_user, repository: repo)
    end
  end

  operation :show,
    operation_id: "get_issue",
    summary: "Get issue",
    parameters: [
      id: [in: :path, description: "Issue ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Issue",
        content: %{"application/json" => [schema: IssueSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    issue = Issues.get!(id)

    conn =
      if issue.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :read_repository, issue.repository_id)
      else
        conn
      end

    current_user = conn.assigns[:current_user]
    repo = conn.assigns[:authorized_repo]
    render(conn, :show, issue: issue, current_user: current_user, repository: repo)
  end

  operation :update,
    operation_id: "update_issue",
    summary: "Update issue",
    parameters: [
      id: [in: :path, description: "Issue ID", schema: %{type: :string}, required: true]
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
              closed_at: %{type: :string, format: :"date-time", nullable: true}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Issue",
        content: %{"application/json" => [schema: IssueSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    issue = Issues.get!(id)

    conn =
      if issue.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, issue.repository_id)
      else
        conn
      end

    issue_params = params |> Map.get("issue", params) |> Map.delete("id")

    current_user = conn.assigns[:current_user]
    repo = conn.assigns[:authorized_repo]

    with {:ok, %Issue{} = issue} <- Issues.update(issue, issue_params) do
      render(conn, :show, issue: issue, current_user: current_user, repository: repo)
    end
  end

  operation :delete,
    operation_id: "delete_issue",
    summary: "Delete issue",
    parameters: [
      id: [in: :path, description: "Issue ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    issue = Issues.get!(id)

    conn =
      if issue.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, issue.repository_id)
      else
        conn
      end

    with {:ok, %Issue{}} <- Issues.delete(issue) do
      send_resp(conn, :no_content, "")
    end
  end
end
