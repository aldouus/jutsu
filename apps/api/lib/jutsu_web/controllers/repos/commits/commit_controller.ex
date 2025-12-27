defmodule JutsuWeb.CommitController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.Commits.CommitSchema
  alias Jutsu.Repos.Commits
  alias Jutsu.Repos.Commit

  action_fallback JutsuWeb.FallbackController

  tags ["commits"]

  operation :index,
    operation_id: "list_commits",
    summary: "List commits",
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
        description: "Commits",
        content: %{
          "application/json" => [schema: %{type: :array, items: CommitSchema.json_schema()}]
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

      %{entries: commits, next_cursor: next} =
        Commits.list_visible_to_user(current_user, repo_id, params)

      render(conn, :index, commits: commits, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation :create,
    operation_id: "create_commit",
    summary: "Create commit",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              repository_id: %{type: :string, format: :uuid},
              sha: %{type: :string},
              message: %{type: :string},
              committed_at: %{type: :string, format: :"date-time"}
            },
            required: [:repository_id, :sha, :message, :committed_at]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: CommitSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    commit_params = Map.get(params, "commit", params)

    case Map.get(commit_params, "repository_id") || Map.get(commit_params, :repository_id) do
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

    with {:ok, %Commit{} = commit} <- Commits.create(commit_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/commits/#{commit}")
      |> render(:show, commit: commit)
    end
  end

  operation :show,
    operation_id: "get_commit",
    summary: "Get commit",
    parameters: [
      id: [in: :path, description: "Commit ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Commit",
        content: %{"application/json" => [schema: CommitSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    commit = get_commit_by_id_or_change_id!(id)

    conn =
      if commit.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :read_repository, commit.repository_id)
      else
        conn
      end

    render(conn, :show, commit: commit)
  end

  operation :list_by_public_repository,
    operation_id: "list_commits_for_public_repository",
    summary: "List commits for a public repository",
    parameters: [
      repository_id: [
        in: :path,
        description: "Repository ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ]
    ],
    responses: [
      ok: [
        description: "Commits",
        content: %{
          "application/json" => [schema: %{type: :array, items: CommitSchema.json_schema()}]
        }
      ]
    ]

  def list_by_public_repository(conn, %{"repository_id" => repository_id}) do
    commits = Commits.list_for_public_repository(repository_id)
    render(conn, :index, commits: commits)
  end

  operation :show_by_change_id,
    operation_id: "get_commit_by_change_id",
    summary: "Get a commit by jj change_id for a public repository",
    parameters: [
      repository_id: [
        in: :path,
        description: "Repository ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ],
      change_id: [
        in: :path,
        description: "jj change ID",
        schema: %{type: :string},
        required: true
      ]
    ],
    responses: [
      ok: [
        description: "Commit",
        content: %{"application/json" => [schema: CommitSchema.json_schema()]}
      ],
      not_found: [description: "Commit not found"]
    ]

  def show_by_change_id(conn, %{"repository_id" => repository_id, "change_id" => change_id}) do
    case Commits.get_for_public_repository(repository_id, change_id) do
      nil -> {:error, :not_found}
      commit -> render(conn, :show, commit: commit)
    end
  end

  defp get_commit_by_id_or_change_id!(id) do
    case Commits.get_by_change_id(id) do
      {:ok, commit} -> commit
      {:error, :not_found} -> Commits.get!(id)
    end
  end

  operation :update,
    operation_id: "update_commit",
    summary: "Update commit",
    parameters: [
      id: [in: :path, description: "Commit ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              sha: %{type: :string},
              message: %{type: :string},
              committed_at: %{type: :string, format: :"date-time"}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Commit",
        content: %{"application/json" => [schema: CommitSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    commit = Commits.get!(id)

    conn =
      if commit.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, commit.repository_id)
      else
        conn
      end

    commit_params = params |> Map.get("commit", params) |> Map.delete("id")

    with {:ok, %Commit{} = commit} <- Commits.update(commit, commit_params) do
      render(conn, :show, commit: commit)
    end
  end

  operation :delete,
    operation_id: "delete_commit",
    summary: "Delete commit",
    parameters: [
      id: [in: :path, description: "Commit ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    commit = Commits.get!(id)

    conn =
      if commit.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, commit.repository_id)
      else
        conn
      end

    with {:ok, %Commit{}} <- Commits.delete(commit) do
      send_resp(conn, :no_content, "")
    end
  end
end
