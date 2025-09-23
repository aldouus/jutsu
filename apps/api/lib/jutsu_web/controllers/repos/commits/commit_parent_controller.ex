defmodule JutsuWeb.CommitParentController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.CommitParent

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags(["commit_parents"])

  operation(:index,
    summary: "List commit parents",
    responses: %{
      200 => Operation.response("CommitParents", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, _params) do
    commit_parents = Repos.list_commit_parents()
    render(conn, :index, commit_parents: commit_parents)
  end

  operation(:create,
    summary: "Create commit parent",
    request_body:
      Operation.request_body("CommitParent", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    commit_parent_params = Map.get(params, "commit_parent", params)

    with {:ok, %CommitParent{} = commit_parent} <-
           Repos.create_commit_parent(commit_parent_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/commit_parents/#{commit_parent}")
      |> render(:show, commit_parent: commit_parent)
    end
  end

  operation(:show,
    summary: "Get commit parent",
    parameters: [id: [in: :path, description: "CommitParent ID", type: :string, required: true]],
    responses: %{
      200 => Operation.response("CommitParent", "application/json", %Schema{type: :object})
    }
  )

  def show(conn, %{"id" => id}) do
    commit_parent = Repos.get_commit_parent!(id)
    render(conn, :show, commit_parent: commit_parent)
  end

  operation(:update,
    summary: "Update commit parent",
    parameters: [id: [in: :path, description: "CommitParent ID", type: :string, required: true]],
    request_body:
      Operation.request_body("CommitParent", "application/json", %Schema{type: :object}),
    responses: %{
      200 => Operation.response("CommitParent", "application/json", %Schema{type: :object})
    }
  )

  def update(conn, %{"id" => id} = params) do
    commit_parent = Repos.get_commit_parent!(id)
    commit_parent_params = params |> Map.get("commit_parent", params) |> Map.delete("id")

    with {:ok, %CommitParent{} = commit_parent} <-
           Repos.update_commit_parent(commit_parent, commit_parent_params) do
      render(conn, :show, commit_parent: commit_parent)
    end
  end

  operation(:delete,
    summary: "Delete commit parent",
    parameters: [id: [in: :path, description: "CommitParent ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    commit_parent = Repos.get_commit_parent!(id)

    with {:ok, %CommitParent{}} <- Repos.delete_commit_parent(commit_parent) do
      send_resp(conn, :no_content, "")
    end
  end
end
