defmodule JutsuWeb.CommitFileController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.Commits.CommitFileSchema
  alias Jutsu.Repos.Commits
  alias Jutsu.Repos.CommitFile

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:create, :update, :delete]

  tags ["commit_files"]

  operation :index,
    operation_id: "list_commit_files",
    summary: "List commit files",
    parameters: [
      commit_id: [
        in: :query,
        description: "Filter by commit ID (accepts database UUID or change_id)",
        schema: %{type: :string},
        required: false
      ]
    ],
    responses: [
      ok: [
        description: "CommitFiles",
        content: %{
          "application/json" => [schema: %{type: :array, items: CommitFileSchema.json_schema()}]
        }
      ]
    ]

  def index(conn, %{"commit_id" => commit_id}) do
    JutsuWeb.Plugs.Authorize.with_repo_from(conn, :read_repository, {:commit, commit_id}, fn conn,
                                                                                             _repo ->
      commit = Commits.get_by_id_or_change_id!(commit_id)
      render(conn, :index, commit_files: Commits.list_files_by_commit(commit.id))
    end)
  end

  def index(conn, _params) do
    render(conn, :index, commit_files: [])
  end

  operation :create,
    operation_id: "create_commit_file",
    summary: "Create commit file",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            required: [:commit_id, :file_id],
            properties: %{
              commit_id: %{type: :string, format: :uuid},
              file_id: %{type: :string, format: :uuid},
              blob_id: %{type: :string, format: :uuid},
              old_blob_id: %{type: :string, format: :uuid},
              change_type: %{type: :string, enum: ["added", "modified", "deleted", "renamed"]},
              lines_added: %{type: :integer},
              lines_deleted: %{type: :integer}
            }
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: CommitFileSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    commit_file_params = Map.get(params, "commit_file", params)

    with {:ok, %CommitFile{} = commit_file} <- Commits.create_file(commit_file_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/commit_files/#{commit_file}")
      |> render(:show, commit_file: commit_file)
    end
  end

  operation :show,
    operation_id: "get_commit_file",
    summary: "Get commit file",
    parameters: [
      id: [in: :path, description: "CommitFile ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "CommitFile",
        content: %{"application/json" => [schema: CommitFileSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    JutsuWeb.Plugs.Authorize.with_repo_from(conn, :read_repository, {:commit_file, id}, fn conn,
                                                                                           _repo ->
      commit_file = Commits.get_file_with_details!(id)
      render(conn, :show, commit_file: commit_file)
    end)
  end

  operation :update,
    operation_id: "update_commit_file",
    summary: "Update commit file",
    parameters: [
      id: [in: :path, description: "CommitFile ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              commit_id: %{type: :string, format: :uuid},
              file_id: %{type: :string, format: :uuid},
              blob_id: %{type: :string, format: :uuid},
              old_blob_id: %{type: :string, format: :uuid},
              change_type: %{type: :string, enum: ["added", "modified", "deleted", "renamed"]},
              lines_added: %{type: :integer},
              lines_deleted: %{type: :integer}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "CommitFile",
        content: %{"application/json" => [schema: CommitFileSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    commit_file = Commits.get_file!(id)
    commit_file_params = params |> Map.get("commit_file", params) |> Map.delete("id")

    with {:ok, %CommitFile{} = commit_file} <-
           Commits.update_file(commit_file, commit_file_params) do
      render(conn, :show, commit_file: commit_file)
    end
  end

  operation :delete,
    operation_id: "delete_commit_file",
    summary: "Delete commit file",
    parameters: [
      id: [in: :path, description: "CommitFile ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    commit_file = Commits.get_file!(id)

    with {:ok, %CommitFile{}} <- Commits.delete_file(commit_file) do
      send_resp(conn, :no_content, "")
    end
  end
end
