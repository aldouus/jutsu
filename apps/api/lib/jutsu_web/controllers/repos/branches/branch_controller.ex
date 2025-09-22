defmodule JutsuWeb.BranchController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias Jutsu.Repos
  alias Jutsu.Repos.Branch

  action_fallback JutsuWeb.FallbackController

  tags(["branches"])

  operation(:index,
    summary: "List branches",
    parameters: [
      repository_id: [in: :query, description: "Repository ID", type: :string, required: true]
    ],
    responses: %{
      200 => Operation.response("Branches", "application/json", %Schema{type: :object}),
      400 => Operation.response("Bad Request", "application/json", %Schema{type: :object})
    }
  )

  def index(conn, params) do
    with repo_id when is_binary(repo_id) <- Map.get(params, "repository_id") do
      %{entries: branches, next_cursor: next} =
        Repos.list_branches_by_repository_paginated(repo_id, params)

      render(conn, :index, branches: branches, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation(:create,
    summary: "Create branch",
    request_body: Operation.request_body("Branch", "application/json", %Schema{type: :object}),
    responses: %{201 => Operation.response("Created", "application/json", %Schema{type: :object})}
  )

  def create(conn, params) do
    branch_params = Map.get(params, "branch", params)

    with {:ok, %Branch{} = branch} <- Repos.create_branch(branch_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/branches/#{branch}")
      |> render(:show, branch: branch)
    end
  end

  operation(:show,
    summary: "Get branch",
    parameters: [id: [in: :path, description: "Branch ID", type: :string, required: true]],
    responses: %{200 => Operation.response("Branch", "application/json", %Schema{type: :object})}
  )

  def show(conn, %{"id" => id}) do
    branch = Repos.get_branch!(id)
    render(conn, :show, branch: branch)
  end

  operation(:update,
    summary: "Update branch",
    parameters: [id: [in: :path, description: "Branch ID", type: :string, required: true]],
    request_body: Operation.request_body("Branch", "application/json", %Schema{type: :object}),
    responses: %{200 => Operation.response("Branch", "application/json", %Schema{type: :object})}
  )

  def update(conn, %{"id" => id} = params) do
    branch = Repos.get_branch!(id)
    branch_params = params |> Map.get("branch", params) |> Map.delete("id")

    with {:ok, %Branch{} = branch} <- Repos.update_branch(branch, branch_params) do
      render(conn, :show, branch: branch)
    end
  end

  operation(:delete,
    summary: "Delete branch",
    parameters: [id: [in: :path, description: "Branch ID", type: :string, required: true]],
    responses: %{
      204 => Operation.response("No Content", "application/json", %Schema{type: :object})
    }
  )

  def delete(conn, %{"id" => id}) do
    branch = Repos.get_branch!(id)

    with {:ok, %Branch{}} <- Repos.delete_branch(branch) do
      send_resp(conn, :no_content, "")
    end
  end
end
