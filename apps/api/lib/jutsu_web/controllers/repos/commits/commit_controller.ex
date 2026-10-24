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
      ],
      bookmark_id: [
        in: :query,
        description: "Filter to commits reachable from this bookmark's head",
        schema: %{type: :string},
        required: false
      ],
      limit: [
        in: :query,
        description: "Maximum number of commits to return (default 50, max 100)",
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
    JutsuWeb.Plugs.Authorize.with_repo(
      conn,
      :read_repository,
      Map.get(params, "repository_id"),
      fn conn, repo ->
        current_user = conn.assigns[:current_user]

        %{entries: commits, next_cursor: next} =
          Commits.list_visible_to_user(current_user, repo.id, params)

        render(conn, :index, commits: commits, next_cursor: next)
      end
    )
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
    repo_id = Map.get(commit_params, "repository_id") || Map.get(commit_params, :repository_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, repo_id, fn conn, _repo ->
      with {:ok, %Commit{} = commit} <- Commits.create(commit_params) do
        conn
        |> put_status(:created)
        |> put_resp_header("location", ~p"/api/commits/#{commit}")
        |> render(:show, commit: commit)
      end
    end)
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

    JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, commit.repository_id, fn conn,
                                                                                        _repo ->
      render(conn, :show, commit: commit)
    end)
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

    JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, commit.repository_id, fn conn,
                                                                                         _repo ->
      commit_params = params |> Map.get("commit", params) |> Map.delete("id")

      with {:ok, %Commit{} = commit} <- Commits.update(commit, commit_params) do
        render(conn, :show, commit: commit)
      end
    end)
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

    JutsuWeb.Plugs.Authorize.with_repo(conn, :write_repository, commit.repository_id, fn conn,
                                                                                         _repo ->
      with {:ok, %Commit{}} <- Commits.delete(commit) do
        send_resp(conn, :no_content, "")
      end
    end)
  end
end
