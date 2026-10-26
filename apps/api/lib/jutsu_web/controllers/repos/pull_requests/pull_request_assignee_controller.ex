defmodule JutsuWeb.PullRequestAssigneeController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.PullRequests.PullRequestAssigneeSchema
  alias Jutsu.Repos.PullRequests
  alias Jutsu.Repos.PullRequestAssignee

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index]

  tags ["pull_request_assignees"]

  operation :index,
    operation_id: "list_pull_request_assignees",
    summary: "List pull request assignees",
    responses: [
      ok: [
        description: "PullRequestAssignees",
        content: %{
          "application/json" => [
            schema: %{type: :array, items: PullRequestAssigneeSchema.json_schema()}
          ]
        }
      ]
    ]

  def index(conn, _params) do
    pull_request_assignees = PullRequests.list_assignees()
    render(conn, :index, pull_request_assignees: pull_request_assignees)
  end

  operation :create,
    operation_id: "create_pull_request_assignee",
    summary: "Create pull request assignee",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              user_id: %{type: :string, format: :uuid},
              pull_request_id: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: PullRequestAssigneeSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    pull_request_assignee_params = Map.get(params, "pull_request_assignee", params)

    pr_id =
      Map.get(pull_request_assignee_params, "pull_request_id") ||
        Map.get(pull_request_assignee_params, :pull_request_id)

    with pr_id when is_binary(pr_id) <- pr_id,
         pr <- PullRequests.get!(pr_id) do
      JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, pr.repository_id, fn conn,
                                                                                       _repo ->
        with {:ok, %PullRequestAssignee{} = pull_request_assignee} <-
               PullRequests.create_assignee(pull_request_assignee_params) do
          conn
          |> put_status(:created)
          |> put_resp_header("location", ~p"/api/pull_request_assignees/#{pull_request_assignee}")
          |> render(:show, pull_request_assignee: pull_request_assignee)
        end
      end)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "pull_request_id is required"})
    end
  end

  operation :show,
    operation_id: "get_pull_request_assignee",
    summary: "Get pull request assignee",
    parameters: [
      id: [
        in: :path,
        description: "PullRequestAssignee ID",
        schema: %{type: :string},
        required: true
      ]
    ],
    responses: [
      ok: [
        description: "PullRequestAssignee",
        content: %{"application/json" => [schema: PullRequestAssigneeSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    pull_request_assignee = PullRequests.get_assignee!(id)
    pr = PullRequests.get!(pull_request_assignee.pull_request_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, pr.repository_id, fn conn, _repo ->
      render(conn, :show, pull_request_assignee: pull_request_assignee)
    end)
  end

  operation :update,
    operation_id: "update_pull_request_assignee",
    summary: "Update pull request assignee",
    parameters: [
      id: [
        in: :path,
        description: "PullRequestAssignee ID",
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
              user_id: %{type: :string, format: :uuid},
              pull_request_id: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "PullRequestAssignee",
        content: %{"application/json" => [schema: PullRequestAssigneeSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    pull_request_assignee = PullRequests.get_assignee!(id)
    pr = PullRequests.get!(pull_request_assignee.pull_request_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, pr.repository_id, fn conn,
                                                                                     _repo ->
      pull_request_assignee_params =
        params |> Map.get("pull_request_assignee", params) |> Map.delete("id")

      with {:ok, %PullRequestAssignee{} = pull_request_assignee} <-
             PullRequests.update_assignee(pull_request_assignee, pull_request_assignee_params) do
        render(conn, :show, pull_request_assignee: pull_request_assignee)
      end
    end)
  end

  operation :delete,
    operation_id: "delete_pull_request_assignee",
    summary: "Delete pull request assignee",
    parameters: [
      id: [
        in: :path,
        description: "PullRequestAssignee ID",
        schema: %{type: :string},
        required: true
      ]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    pull_request_assignee = PullRequests.get_assignee!(id)
    pr = PullRequests.get!(pull_request_assignee.pull_request_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, pr.repository_id, fn conn,
                                                                                     _repo ->
      with {:ok, %PullRequestAssignee{}} <-
             PullRequests.delete_assignee(pull_request_assignee) do
        send_resp(conn, :no_content, "")
      end
    end)
  end
end
