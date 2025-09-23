defmodule JutsuWeb.CommitController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.Commit

  action_fallback JutsuWeb.FallbackController

  tags(["commits"])

  operation(:index,
    summary: "List commits",
    parameters: [
      repository_id: [in: :query, description: "Repository ID", type: :string, required: true]
    ],
    responses: %{
      200 => Operation.response("Commits", "application/json", %Schema{type: :object}),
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

      %{entries: commits, next_cursor: next} =
        Repos.list_commits_visible_to_user(current_user, repo_id, params)

      render(conn, :index, commits: commits, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation(:create,
    summary: "Create commit",
    request_body: Operation.request_body("Commit", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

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

    with {:ok, %Commit{} = commit} <- Repos.create_commit(commit_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/commits/#{commit}")
      |> render(:show, commit: commit)
    end
  end

  operation(:show,
    summary: "Get commit",
    parameters: [id: [in: :path, description: "Commit ID", type: :string, required: true]],
    responses: %{200 => Operation.response("Commit", "application/json", %Schema{type: :object})}
  )

  def show(conn, %{"id" => id}) do
    commit = Repos.get_commit!(id)

    conn =
      if commit.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :read_repository, commit.repository_id)
      else
        conn
      end

    render(conn, :show, commit: commit)
  end

  operation(:update,
    summary: "Update commit",
    parameters: [id: [in: :path, description: "Commit ID", type: :string, required: true]],
    request_body: Operation.request_body("Commit", "application/json", %Schema{type: :object}),
    responses: %{200 => Operation.response("Commit", "application/json", %Schema{type: :object})}
  )

  def update(conn, %{"id" => id} = params) do
    commit = Repos.get_commit!(id)

    conn =
      if commit.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, commit.repository_id)
      else
        conn
      end

    commit_params = params |> Map.get("commit", params) |> Map.delete("id")

    with {:ok, %Commit{} = commit} <- Repos.update_commit(commit, commit_params) do
      render(conn, :show, commit: commit)
    end
  end

  operation(:delete,
    summary: "Delete commit",
    parameters: [id: [in: :path, description: "Commit ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    commit = Repos.get_commit!(id)

    conn =
      if commit.repository_id do
        JutsuWeb.Plugs.Authorize.authorize_repo(conn, :write_repository, commit.repository_id)
      else
        conn
      end

    with {:ok, %Commit{}} <- Repos.delete_commit(commit) do
      send_resp(conn, :no_content, "")
    end
  end
end
