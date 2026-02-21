defmodule JutsuWeb.ActionTaskLogController do
  use JutsuWeb, :controller

  alias Jutsu.Actions

  action_fallback JutsuWeb.FallbackController

  def index(conn, %{"id" => task_id} = params) do
    case Actions.get_task(task_id) do
      nil ->
        {:error, :not_found}

      task ->
        run = Actions.get_run!(task.run_id)
        conn = authorize_actions_read(conn, run.repository_id)
        if conn.halted, do: conn

        logs = Actions.list_logs(task_id, params)

        json(conn, %{
          data:
            Enum.map(logs, fn log ->
              %{
                line_number: log.line_number,
                timestamp: log.timestamp,
                content: log.content
              }
            end),
          task_log_length: task.log_length
        })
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
end
