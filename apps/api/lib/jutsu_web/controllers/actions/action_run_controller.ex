defmodule JutsuWeb.ActionRunController do
  use JutsuWeb, :controller

  alias Jutsu.Actions

  action_fallback JutsuWeb.FallbackController

  def index(conn, params) do
    repo_id = Map.get(params, "repository_id")

    unless repo_id do
      conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"}) |> halt()
    end

    conn = authorize_actions_read(conn, repo_id)
    if conn.halted, do: conn

    %{entries: runs, next_cursor: next} = Actions.list_runs(params)

    json(conn, %{
      data: Enum.map(runs, &serialize_run/1),
      next_cursor: next
    })
  end

  def show(conn, %{"id" => id}) do
    case Actions.get_run_with_tasks(id) do
      nil ->
        {:error, :not_found}

      run ->
        conn = authorize_actions_read(conn, run.repository_id)
        if conn.halted, do: conn

        json(conn, %{data: serialize_run_with_tasks(run)})
    end
  end

  def rerun(conn, %{"id" => id}) do
    case Actions.get_run(id) do
      nil ->
        {:error, :not_found}

      run ->
        conn = authorize_actions_write(conn, run.repository_id)
        if conn.halted, do: conn

        repository = Jutsu.Repo.get!(Jutsu.Repos.Repository, run.repository_id)
        current_user = conn.assigns[:current_user]
        repo_path = Jutsu.Git.Storage.repo_path(repository.url)
        tree_ref = run.sha || "HEAD"
        workflow_path = ".jutsu/workflows/#{run.workflow_id}"

        workflow_content =
          case System.cmd("git", ["show", "#{tree_ref}:#{workflow_path}"],
                 cd: repo_path,
                 stderr_to_stdout: true
               ) do
            {content, 0} -> content
            _ -> ""
          end

        Jutsu.Actions.Workers.WorkflowDispatchWorker.new(%{
          "repository_id" => run.repository_id,
          "workflow_file" => run.workflow_id,
          "workflow_content" => workflow_content,
          "event" => run.event,
          "ref" => run.ref,
          "sha" => run.sha,
          "actor_id" => current_user.id,
          "event_payload" => run.event_payload
        })
        |> Oban.insert()

        json(conn, %{message: "re-run queued"})
    end
  end

  def cancel(conn, %{"id" => id}) do
    case Actions.get_run(id) do
      nil ->
        {:error, :not_found}

      run ->
        conn = authorize_actions_write(conn, run.repository_id)
        if conn.halted, do: conn

        Actions.cancel_run(run)
        json(conn, %{message: "run cancelled"})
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

  defp authorize_actions_write(conn, repo_id) do
    repo = Jutsu.Repo.get(Jutsu.Repos.Repository, repo_id)
    current_user = conn.assigns[:current_user]

    case Bodyguard.permit(JutsuWeb.Policies.ActionsPolicy, :actions_write, current_user, repo) do
      :ok -> conn
      {:error, _} -> conn |> put_status(:forbidden) |> json(%{error: "forbidden"}) |> halt()
    end
  end

  defp serialize_run(run) do
    %{
      id: run.id,
      repository_id: run.repository_id,
      workflow_id: run.workflow_id,
      run_number: run.run_number,
      title: run.title,
      status: run.status,
      event: run.event,
      ref: run.ref,
      sha: run.sha,
      trigger_actor_id: run.trigger_actor_id,
      started_at: run.started_at,
      completed_at: run.completed_at,
      inserted_at: run.inserted_at
    }
  end

  defp serialize_run_with_tasks(run) do
    run_data = serialize_run(run)

    tasks =
      (run.tasks || [])
      |> Enum.map(fn task ->
        %{
          id: task.id,
          job_id: task.job_id,
          name: task.name,
          status: task.status,
          runner_id: task.runner_id,
          labels: task.labels,
          needs: task.needs,
          log_length: task.log_length,
          started_at: task.started_at,
          completed_at: task.completed_at
        }
      end)

    Map.put(run_data, :tasks, tasks)
  end
end
