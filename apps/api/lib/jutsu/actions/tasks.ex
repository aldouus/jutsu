defmodule Jutsu.Actions.Tasks do
  import Ecto.Query
  alias Jutsu.Repo
  alias Jutsu.Actions.{Task, TaskStep, TaskLog, Run, Secrets}

  # Task CRUD

  def list_tasks_by_run(run_id, opts \\ []) do
    tasks =
      from(t in Task,
        where: t.run_id == ^run_id,
        order_by: [asc: t.inserted_at]
      )
      |> Repo.all()

    if Keyword.get(opts, :preload_steps, false) do
      Repo.preload(tasks, steps: from(s in TaskStep, order_by: s.step_number))
    else
      tasks
    end
  end

  def get_task(nil), do: nil
  def get_task(id), do: Repo.get(Task, id)
  def get_task!(id), do: Repo.get!(Task, id)

  def get_task_by_int_id(int_id) when is_integer(int_id) do
    Repo.get_by(Task, int_id: int_id)
  end

  def get_task_with_steps(id) do
    Task
    |> Repo.get(id)
    |> Repo.preload(steps: from(s in TaskStep, order_by: s.step_number))
  end

  def create_task(attrs) do
    uuid = Ecto.UUID.generate()
    int_id = Jutsu.Actions.Crypto.uuid_to_int_id(uuid)

    %Task{}
    |> Task.changeset(attrs)
    |> Ecto.Changeset.put_change(:id, uuid)
    |> Ecto.Changeset.put_change(:int_id, int_id)
    |> Repo.insert()
  end

  def update_task_status(%Task{} = task, attrs) do
    task
    |> Task.status_changeset(attrs)
    |> Repo.update()
  end

  def runner_owns_task?(%{id: runner_id} = runner, %Task{} = task) do
    task = Repo.preload(task, :run)
    task.runner_id == runner_id and task_in_runner_scope?(runner, task.run.repository_id)
  end

  def runner_owns_task?(_runner, _task), do: false

  def task_in_runner_scope?(%{owner_type: "repository", owner_id: owner_id}, repository_id)
      when is_binary(owner_id) do
    owner_id == repository_id
  end

  def task_in_runner_scope?(%{owner_type: "user", owner_id: owner_id}, repository_id)
      when is_binary(owner_id) do
    case Repo.get(Jutsu.Repos.Repository, repository_id) do
      %{owner_user_id: ^owner_id, owner_team_id: nil} -> true
      _ -> false
    end
  end

  def task_in_runner_scope?(%{owner_type: "system"}, _repository_id), do: true
  def task_in_runner_scope?(_runner, _repository_id), do: false

  # Task scheduling: find a queued task matching runner labels and assign it

  def fetch_task_for_runner(runner, tasks_version) do
    current_version = get_tasks_version()

    if current_version <= tasks_version do
      {:ok, nil, current_version}
    else
      case Repo.transaction(fn -> assign_next_task(runner) end) do
        {:ok, nil} ->
          {:ok, nil, current_version}

        {:ok, assigned_task} ->
          {:ok, assigned_task, current_version}

        {:error, :secrets_unavailable} ->
          {:error, :secrets_unavailable}

        {:error, _} ->
          {:ok, nil, current_version}
      end
    end
  end

  defp assign_next_task(%{id: runner_id} = runner) do
    case find_assignable_task(runner) do
      nil ->
        nil

      task ->
        task = Repo.preload(task, run: :repository)

        case Secrets.fetch_decrypted_secrets("repository", task.run.repository_id) do
          {:error, _} ->
            Repo.rollback(:secrets_unavailable)

          {:ok, _secrets} ->
            updated_task =
              task
              |> Task.assign_changeset(runner_id)
              |> Repo.update!()

            run = task.run

            if run.status == "queued" do
              run
              |> Run.status_changeset("in_progress",
                started_at: DateTime.utc_now() |> DateTime.truncate(:second)
              )
              |> Repo.update!()
            end

            Repo.preload(updated_task, run: :repository)
        end
    end
  end

  defp find_assignable_task(runner) do
    runner_labels = runner_label_set(runner)

    from(t in Task,
      where: t.status == "queued",
      where: is_nil(t.runner_id),
      join: r in Run,
      on: r.id == t.run_id,
      where: r.status in ["queued", "in_progress"],
      where:
        t.labels == [] or fragment("? <@ ?", t.labels, type(^runner_labels, {:array, :string})),
      where:
        t.needs == [] or
          fragment(
            """
            NOT EXISTS (
              SELECT 1
              FROM unnest(?) AS need
              WHERE NOT EXISTS (
                SELECT 1
                FROM action_tasks dep
                WHERE dep.run_id = ?
                  AND dep.job_id = need
                  AND dep.status = 'success'
              )
            )
            """,
            t.needs,
            t.run_id
          ),
      order_by: [asc: t.inserted_at],
      limit: 1,
      lock: "FOR UPDATE SKIP LOCKED"
    )
    |> scope_tasks_to_runner(runner)
    |> Repo.one()
  end

  defp runner_label_set(runner) do
    labels = runner.labels || []
    shorts = Enum.map(labels, fn label -> label |> String.split(":") |> hd() end)
    Enum.uniq(labels ++ shorts)
  end

  defp scope_tasks_to_runner(query, %{owner_type: "repository", owner_id: owner_id})
       when is_binary(owner_id) do
    from([t, r] in query, where: r.repository_id == ^owner_id)
  end

  defp scope_tasks_to_runner(query, %{owner_type: "user", owner_id: owner_id})
       when is_binary(owner_id) do
    from([t, r] in query,
      join: repo in Jutsu.Repos.Repository,
      on: repo.id == r.repository_id,
      where: repo.owner_user_id == ^owner_id,
      where: is_nil(repo.owner_team_id)
    )
  end

  defp scope_tasks_to_runner(query, %{owner_type: "system"}), do: query

  defp scope_tasks_to_runner(query, _runner) do
    from([t, r] in query, where: false)
  end

  # Check if all tasks in a run are done and update run status accordingly

  def maybe_complete_run(run_id) do
    tasks = list_tasks_by_run(run_id)

    if Enum.all?(tasks, &(&1.status in ["success", "failure", "cancelled", "skipped"])) do
      run = Repo.get!(Run, run_id)
      now = DateTime.utc_now() |> DateTime.truncate(:second)

      final_status =
        cond do
          Enum.any?(tasks, &(&1.status == "failure")) -> "failure"
          Enum.any?(tasks, &(&1.status == "cancelled")) -> "cancelled"
          true -> "success"
        end

      run
      |> Run.status_changeset(final_status, completed_at: now)
      |> Repo.update()
    else
      :not_complete
    end
  end

  # Task steps

  def upsert_task_step(task_id, attrs) do
    case Repo.get_by(TaskStep,
           task_id: task_id,
           step_number: attrs[:step_number] || attrs["step_number"]
         ) do
      nil ->
        %TaskStep{}
        |> TaskStep.changeset(Map.put(attrs, :task_id, task_id))
        |> Repo.insert()

      step ->
        step
        |> TaskStep.status_changeset(attrs)
        |> Repo.update()
    end
  end

  # Task logs

  def append_logs(task_id, rows) do
    entries =
      Enum.map(rows, fn row ->
        now = DateTime.utc_now() |> DateTime.truncate(:second)

        %{
          id: Ecto.UUID.generate(),
          task_id: task_id,
          line_number: row.line_number,
          timestamp: row.timestamp || now,
          content: row.content,
          inserted_at: now,
          updated_at: now
        }
      end)

    {count, _} =
      Repo.insert_all(TaskLog, entries,
        on_conflict: :nothing,
        conflict_target: [:task_id, :line_number]
      )

    # Update log_length on task
    max_line =
      from(l in TaskLog,
        where: l.task_id == ^task_id,
        select: max(l.line_number)
      )
      |> Repo.one()

    if max_line do
      from(t in Task, where: t.id == ^task_id)
      |> Repo.update_all(set: [log_length: max_line])
    end

    {:ok, count}
  end

  def list_logs(task_id, opts \\ %{}) do
    after_line = Map.get(opts, "after", 0)
    limit = Map.get(opts, "limit", 1000) |> min(5000)

    from(l in TaskLog,
      where: l.task_id == ^task_id,
      where: l.line_number > ^after_line,
      order_by: [asc: l.line_number],
      limit: ^limit
    )
    |> Repo.all()
  end

  # Global tasks version

  def get_tasks_version do
    from(v in "action_tasks_version", select: v.version, limit: 1)
    |> Repo.one() || 0
  end

  def increment_tasks_version do
    from(v in "action_tasks_version", update: [inc: [version: 1]])
    |> Repo.update_all([])
  end

  # Timeout stale runs

  def cancel_stale_runs(timeout_minutes \\ 360) do
    threshold = DateTime.utc_now() |> DateTime.add(-timeout_minutes * 60, :second)

    stale_runs =
      from(r in Run,
        where: r.status in ["queued", "in_progress"],
        where: r.inserted_at < ^threshold
      )
      |> Repo.all()

    now = DateTime.utc_now() |> DateTime.truncate(:second)

    for run <- stale_runs do
      run |> Run.status_changeset("cancelled", completed_at: now) |> Repo.update()

      from(t in Task, where: t.run_id == ^run.id and t.status in ["queued", "in_progress"])
      |> Repo.update_all(set: [status: "cancelled", completed_at: now])
    end

    length(stale_runs)
  end
end
