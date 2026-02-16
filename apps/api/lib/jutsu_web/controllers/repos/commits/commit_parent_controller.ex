defmodule JutsuWeb.CommitParentController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.Commits.CommitParentSchema
  alias Jutsu.Repos.Commits
  alias Jutsu.Repos.CommitParent

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags ["commit_parents"]

  operation :index,
    operation_id: "list_commit_parents",
    summary: "List commit parents",
    responses: [
      ok: [
        description: "CommitParents",
        content: %{
          "application/json" => [schema: %{type: :array, items: CommitParentSchema.json_schema()}]
        }
      ]
    ]

  def index(conn, _params) do
    commit_parents = Commits.list_parents()
    render(conn, :index, commit_parents: commit_parents)
  end

  operation :create,
    operation_id: "create_commit_parent",
    summary: "Create commit parent",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              commit_id: %{type: :string, format: :uuid},
              parent_commit_id: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: CommitParentSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    commit_parent_params = Map.get(params, "commit_parent", params)

    with {:ok, %CommitParent{} = commit_parent} <-
           Commits.create_parent(commit_parent_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/commit_parents/#{commit_parent}")
      |> render(:show, commit_parent: commit_parent)
    end
  end

  operation :show,
    operation_id: "get_commit_parent",
    summary: "Get commit parent",
    parameters: [
      id: [in: :path, description: "CommitParent ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "CommitParent",
        content: %{"application/json" => [schema: CommitParentSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    commit_parent = Commits.get_parent!(id)
    render(conn, :show, commit_parent: commit_parent)
  end

  operation :update,
    operation_id: "update_commit_parent",
    summary: "Update commit parent",
    parameters: [
      id: [in: :path, description: "CommitParent ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              commit_id: %{type: :string, format: :uuid},
              parent_commit_id: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "CommitParent",
        content: %{"application/json" => [schema: CommitParentSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    commit_parent = Commits.get_parent!(id)
    commit_parent_params = params |> Map.get("commit_parent", params) |> Map.delete("id")

    with {:ok, %CommitParent{} = commit_parent} <-
           Commits.update_parent(commit_parent, commit_parent_params) do
      render(conn, :show, commit_parent: commit_parent)
    end
  end

  operation :delete,
    operation_id: "delete_commit_parent",
    summary: "Delete commit parent",
    parameters: [
      id: [in: :path, description: "CommitParent ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    commit_parent = Commits.get_parent!(id)

    with {:ok, %CommitParent{}} <- Commits.delete_parent(commit_parent) do
      send_resp(conn, :no_content, "")
    end
  end
end
