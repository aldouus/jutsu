defmodule JutsuWeb.BranchController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.Branches.BranchSchema
  alias Jutsu.Repos.Branches
  alias Jutsu.Repos.Branch
  alias JutsuWeb.Plugs.Authorize

  action_fallback JutsuWeb.FallbackController

  tags ["branches"]

  operation :index,
    operation_id: "list_branches",
    summary: "List branches",
    parameters: [
      repository_id: [
        in: :query,
        description: "Repository ID",
        schema: %{type: :string},
        required: true
      ]
    ],
    responses: [
      ok: [
        description: "Branches",
        content: %{
          "application/json" => [schema: %{type: :array, items: BranchSchema.json_schema()}]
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
        Authorize.authorize_repo(
          conn,
          :read_repository,
          repo_id
        )

      current_user = conn.assigns[:current_user]

      %{entries: branches, next_cursor: next} =
        Branches.list_visible_to_user(current_user, repo_id, params)

      render(conn, :index, branches: branches, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation :create,
    operation_id: "create_branch",
    summary: "Create branch",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              repository_id: %{type: :string, format: :uuid},
              name: %{type: :string},
              head_commit_id: %{type: :string, format: :uuid}
            },
            required: [:repository_id, :name]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: BranchSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    branch_params = Map.get(params, "branch", params)

    case Map.get(branch_params, "repository_id") || Map.get(branch_params, :repository_id) do
      repo_id when is_binary(repo_id) ->
        conn =
          Authorize.authorize_repo(
            conn,
            :write_repository,
            repo_id
          )

        conn

      _ ->
        :ok
    end

    with {:ok, %Branch{} = branch} <- Branches.create(branch_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/branches/#{branch}")
      |> render(:show, branch: branch)
    end
  end

  operation :show,
    operation_id: "get_branch",
    summary: "Get branch",
    parameters: [
      id: [in: :path, description: "Branch ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Branch",
        content: %{"application/json" => [schema: BranchSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    branch = Branches.get!(id)

    conn =
      if branch.repository_id do
        Authorize.authorize_repo(conn, :read_repository, branch.repository_id)
      else
        conn
      end

    render(conn, :show, branch: branch)
  end

  operation :update,
    operation_id: "update_branch",
    summary: "Update branch",
    parameters: [
      id: [in: :path, description: "Branch ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              head_commit_id: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Branch",
        content: %{"application/json" => [schema: BranchSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    branch = Branches.get!(id)

    conn =
      if branch.repository_id do
        Authorize.authorize_repo(conn, :write_repository, branch.repository_id)
      else
        conn
      end

    branch_params = params |> Map.get("branch", params) |> Map.delete("id")

    with {:ok, %Branch{} = branch} <- Branches.update(branch, branch_params) do
      render(conn, :show, branch: branch)
    end
  end

  operation :delete,
    operation_id: "delete_branch",
    summary: "Delete branch",
    parameters: [
      id: [in: :path, description: "Branch ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    branch = Branches.get!(id)

    conn =
      if branch.repository_id do
        Authorize.authorize_repo(conn, :write_repository, branch.repository_id)
      else
        conn
      end

    with {:ok, %Branch{}} <- Branches.delete(branch) do
      send_resp(conn, :no_content, "")
    end
  end
end
