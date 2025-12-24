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
      repository_id: [in: :query, description: "Repository ID", schema: %{type: :string}, required: true]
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

      %{entries: pull_requests, next_cursor: next} =
        PullRequests.list_visible_to_user(current_user, repo_id, params)

      render(conn, :index, pull_requests: pull_requests, next_cursor: next)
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
              merged_at: %{type: :string, format: :"date-time"},
              closed_at: %{type: :string, format: :"date-time"}
            },
            required: [:repository_id, :title, :status, :merged_at, :closed_at]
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

    case Map.get(pull_request_params, "repository_id") ||
           Map.get(pull_request_params, :repository_id) do
      repo_id when is_binary(repo_id) ->
        conn =
          JutsuWeb.Plugs.Authorize.authorize_repo(
            conn,
            :write_repository,
            repo_id
          )

        conn

      _ ->
        :ok
    end

    with {:ok, %PullRequest{} = pull_request} <- PullRequests.create(pull_request_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/pull_requests/#{pull_request}")
      |> render(:show, pull_request: pull_request)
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

    render(conn, :show, pull_request: pull_request)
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
              merged_at: %{type: :string, format: :"date-time"},
              closed_at: %{type: :string, format: :"date-time"}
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
      render(conn, :show, pull_request: pull_request)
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
end
