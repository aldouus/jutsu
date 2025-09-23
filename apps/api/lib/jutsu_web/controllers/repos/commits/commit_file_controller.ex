defmodule JutsuWeb.CommitFileController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.CommitFile

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags(["commit_files"])

  operation(:index,
    summary: "List commit files",
    responses: %{
      200 => Operation.response("CommitFiles", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, _params) do
    commit_files = Repos.list_commit_files()
    render(conn, :index, commit_files: commit_files)
  end

  operation(:create,
    summary: "Create commit file",
    request_body:
      Operation.request_body("CommitFile", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    commit_file_params = Map.get(params, "commit_file", params)

    with {:ok, %CommitFile{} = commit_file} <- Repos.create_commit_file(commit_file_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/commit_files/#{commit_file}")
      |> render(:show, commit_file: commit_file)
    end
  end

  operation(:show,
    summary: "Get commit file",
    parameters: [id: [in: :path, description: "CommitFile ID", type: :string, required: true]],
    responses: %{
      200 => Operation.response("CommitFile", "application/json", %Schema{type: :object})
    }
  )

  def show(conn, %{"id" => id}) do
    commit_file = Repos.get_commit_file!(id)
    render(conn, :show, commit_file: commit_file)
  end

  operation(:delete,
    summary: "Delete commit file",
    parameters: [id: [in: :path, description: "CommitFile ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def update(conn, %{"id" => id} = params) do
    commit_file = Repos.get_commit_file!(id)
    commit_file_params = params |> Map.get("commit_file", params) |> Map.delete("id")

    with {:ok, %CommitFile{} = commit_file} <-
           Repos.update_commit_file(commit_file, commit_file_params) do
      render(conn, :show, commit_file: commit_file)
    end
  end

  operation(:update,
    summary: "Update commit file",
    parameters: [id: [in: :path, description: "CommitFile ID", type: :string, required: true]],
    request_body:
      Operation.request_body("CommitFile", "application/json", %Schema{type: :object}),
    responses: %{
      200 => Operation.response("CommitFile", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    commit_file = Repos.get_commit_file!(id)

    with {:ok, %CommitFile{}} <- Repos.delete_commit_file(commit_file) do
      send_resp(conn, :no_content, "")
    end
  end
end
