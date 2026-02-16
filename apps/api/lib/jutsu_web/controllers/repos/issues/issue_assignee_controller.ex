defmodule JutsuWeb.IssueAssigneeController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.Issues.IssueAssigneeSchema
  alias Jutsu.Repos.Issues
  alias Jutsu.Repos.IssueAssignee

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags ["issue_assignees"]

  operation :index,
    operation_id: "list_issue_assignees",
    summary: "List issue assignees",
    responses: [
      ok: [
        description: "IssueAssignees",
        content: %{
          "application/json" => [schema: %{type: :array, items: IssueAssigneeSchema.json_schema()}]
        }
      ]
    ]

  def index(conn, _params) do
    issue_assignees = Issues.list_assignees()
    render(conn, :index, issue_assignees: issue_assignees)
  end

  operation :create,
    operation_id: "create_issue_assignee",
    summary: "Create issue assignee",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              user_id: %{type: :string, format: :uuid},
              issue_id: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: IssueAssigneeSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    issue_assignee_params = Map.get(params, "issue_assignee", params)

    with {:ok, %IssueAssignee{} = issue_assignee} <-
           Issues.create_assignee(issue_assignee_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/issue_assignees/#{issue_assignee}")
      |> render(:show, issue_assignee: issue_assignee)
    end
  end

  operation :show,
    operation_id: "get_issue_assignee",
    summary: "Get issue assignee",
    parameters: [
      id: [in: :path, description: "IssueAssignee ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "IssueAssignee",
        content: %{"application/json" => [schema: IssueAssigneeSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    issue_assignee = Issues.get_assignee!(id)
    render(conn, :show, issue_assignee: issue_assignee)
  end

  operation :update,
    operation_id: "update_issue_assignee",
    summary: "Update issue assignee",
    parameters: [
      id: [in: :path, description: "IssueAssignee ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              user_id: %{type: :string, format: :uuid},
              issue_id: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "IssueAssignee",
        content: %{"application/json" => [schema: IssueAssigneeSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    issue_assignee = Issues.get_assignee!(id)
    issue_assignee_params = params |> Map.get("issue_assignee", params) |> Map.delete("id")

    with {:ok, %IssueAssignee{} = issue_assignee} <-
           Issues.update_assignee(issue_assignee, issue_assignee_params) do
      render(conn, :show, issue_assignee: issue_assignee)
    end
  end

  operation :delete,
    operation_id: "delete_issue_assignee",
    summary: "Delete issue assignee",
    parameters: [
      id: [in: :path, description: "IssueAssignee ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    issue_assignee = Issues.get_assignee!(id)

    with {:ok, %IssueAssignee{}} <- Issues.delete_assignee(issue_assignee) do
      send_resp(conn, :no_content, "")
    end
  end
end
