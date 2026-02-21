defmodule JutsuWeb.ActionTaskController do
  use JutsuWeb, :controller

  alias Jutsu.Actions

  action_fallback JutsuWeb.FallbackController

  tags ["actions"]

  operation :index,
    operation_id: "list_action_tasks",
    summary: "List tasks for an action run",
    security: [%{"bearer" => []}],
    parameters: [
      run_id: [in: :path, schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [description: "List of tasks", content: %{"application/json" => [schema: %{type: :object, properties: %{data: %{type: :array, items: %{type: :object}}}}]}],
      not_found: [description: "Not found"]
    ]

  def index(conn, %{"run_id" => run_id}) do
    case Actions.get_run(run_id) do
      nil ->
        {:error, :not_found}

      run ->
        conn = authorize_actions_read(conn, run.repository_id)
        if conn.halted, do: conn

        tasks = Actions.list_tasks_by_run(run_id, preload_steps: true)

        json(conn, %{
          data: Enum.map(tasks, &serialize_task_with_steps/1)
        })
    end
  end

  operation :show,
    operation_id: "get_action_task",
    summary: "Get an action task",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [description: "Action task", content: %{"application/json" => [schema: %{type: :object}]}],
      not_found: [description: "Not found"]
    ]

  def show(conn, %{"id" => id}) do
    case Actions.get_task_with_steps(id) do
      nil ->
        {:error, :not_found}

      task ->
        run = Actions.get_run!(task.run_id)
        conn = authorize_actions_read(conn, run.repository_id)
        if conn.halted, do: conn

        json(conn, %{data: serialize_task_with_steps(task)})
    end
  end

  defp authorize_actions_read(conn, repo_id) do
    repo = Jutsu.Repo.get(Jutsu.Repos.Repository, repo_id)
    current_user = conn.assigns[:current_user]

    case Bodyguard.permit(JutsuWeb.Policies.ActionsPolicy, :actions_read, current_user, repo) do
      :ok -> conn
      {:error, _} -> conn |> put_status(:forbidden) |> json(%{error: "forbidden"}) |> halt()
    end
  end

  defp serialize_task(task) do
    %{
      id: task.id,
      run_id: task.run_id,
      job_id: task.job_id,
      name: task.name,
      status: task.status,
      runner_id: task.runner_id,
      labels: task.labels,
      needs: task.needs,
      log_length: task.log_length,
      started_at: task.started_at,
      completed_at: task.completed_at,
      inserted_at: task.inserted_at
    }
  end

  defp serialize_task_with_steps(task) do
    task_data = serialize_task(task)

    steps =
      (task.steps || [])
      |> Enum.map(fn step ->
        %{
          id: step.id,
          step_number: step.step_number,
          name: step.name,
          status: step.status,
          log_index: step.log_index,
          log_length: step.log_length,
          started_at: step.started_at,
          completed_at: step.completed_at
        }
      end)

    Map.put(task_data, :steps, steps)
  end
end
