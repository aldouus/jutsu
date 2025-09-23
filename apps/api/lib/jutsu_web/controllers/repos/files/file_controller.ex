defmodule JutsuWeb.FileController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.File

  action_fallback JutsuWeb.FallbackController

  tags(["files"])

  operation(:index,
    summary: "List files",
    parameters: [
      repository_id: [in: :query, description: "Repository ID", type: :string, required: true]
    ],
    responses: %{
      200 => Operation.response("Files", "application/json", %Schema{type: :object}),
      400 => Operation.response("Bad Request", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, params) do
    with repo_id when is_binary(repo_id) <- Map.get(params, "repository_id") do
      conn =
        JutsuWeb.Plugs.Authorize.authorize_repo(
          conn,
          :read_repository,
          repo_id
        )

      current_user = conn.assigns[:current_user]

      %{entries: files, next_cursor: next} =
        Repos.list_files_visible_to_user(current_user, repo_id, params)

      render(conn, :index, files: files, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation(:create,
    summary: "Create file",
    request_body: Operation.request_body("File", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    file_params = Map.get(params, "file", params)

    case Map.get(file_params, "repository_id") || Map.get(file_params, :repository_id) do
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

    with {:ok, %File{} = file} <- Repos.create_file(file_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/files/#{file}")
      |> render(:show, file: file)
    end
  end

  operation(:show,
    summary: "Get file",
    parameters: [id: [in: :path, description: "File ID", type: :string, required: true]],
    responses: %{200 => Operation.response("File", "application/json", %Schema{type: :object})}
  )

  def show(conn, %{"id" => id}) do
    file = Repos.get_file!(id)

    conn =
      if file.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :read_repository, file.repository_id)
      else
        conn
      end

    render(conn, :show, file: file)
  end

  operation(:update,
    summary: "Update file",
    parameters: [id: [in: :path, description: "File ID", type: :string, required: true]],
    request_body: Operation.request_body("File", "application/json", %Schema{type: :object}),
    responses: %{200 => Operation.response("File", "application/json", %Schema{type: :object})}
  )

  def update(conn, %{"id" => id} = params) do
    file = Repos.get_file!(id)

    conn =
      if file.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, file.repository_id)
      else
        conn
      end

    file_params = params |> Map.get("file", params) |> Map.delete("id")

    with {:ok, %File{} = file} <- Repos.update_file(file, file_params) do
      render(conn, :show, file: file)
    end
  end

  operation(:delete,
    summary: "Delete file",
    parameters: [id: [in: :path, description: "File ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    file = Repos.get_file!(id)

    conn =
      if file.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, file.repository_id)
      else
        conn
      end

    with {:ok, %File{}} <- Repos.delete_file(file) do
      send_resp(conn, :no_content, "")
    end
  end
end
