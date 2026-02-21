defmodule Jutsu.Actions.Tasks do
  import Ecto.Query
  alias Jutsu.Repo
  alias Jutsu.Actions.{Task, TaskStep, TaskLog, Run}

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

  # Task scheduling: find a queued task matching runner labels and assign it

  def fetch_task_for_runner(%{id: runner_id, labels: runner_labels}, tasks_version) do
    current_version = get_tasks_version()

    if current_version <= tasks_version do
      {:ok, nil, current_version}
    else
      task = find_assignable_task(runner_labels)

      case task do
        nil ->
          {:ok, nil, current_version}

        task ->
          case assign_task(task, runner_id) do
            {:ok, assigned_task} ->
              assigned_task = Repo.preload(assigned_task, run: :repository)
              {:ok, assigned_task, current_version}

            {:error, _} ->
              {:ok, nil, current_version}
          end
      end
    end
  end

  defp find_assignable_task(runner_labels) do
    from(t in Task,
      where: t.status == "queued",
      where: is_nil(t.runner_id),
      join: r in Run,
      on: r.id == t.run_id,
      where: r.status in ["queued", "in_progress"],
      order_by: [asc: t.inserted_at],
      limit: 1,
      lock: "FOR UPDATE SKIP LOCKED"
    )
    |> Repo.one()
    |> case do
      nil ->
        nil

      task ->
        # Check if task labels match runner labels (empty labels = any runner)
        # Runner labels may include execution info (e.g. "ubuntu-latest:docker://...")
        # so we compare against both the full label and the short name (before ":")
        runner_short_labels = Enum.map(runner_labels, fn l -> l |> String.split(":") |> hd() end)
        all_runner_labels = MapSet.new(runner_labels ++ runner_short_labels)
        if task.labels == [] or Enum.any?(task.labels, &MapSet.member?(all_runner_labels, &1)) do
          # Check if all dependencies are satisfied
          if dependencies_met?(task) do
            task
          else
            nil
          end
        else
          nil
        end
    end
  end

  defp dependencies_met?(%Task{needs: []}), do: true

  defp dependencies_met?(%Task{needs: needs, run_id: run_id}) do
    completed_jobs =
      from(t in Task,
        where: t.run_id == ^run_id and t.status == "success",
        select: t.job_id
      )
      |> Repo.all()
      |> MapSet.new()

    Enum.all?(needs, &MapSet.member?(completed_jobs, &1))
  end

  defp assign_task(%Task{} = task, runner_id) do
    Repo.transaction(fn ->
      updated_task =
        task
        |> Task.assign_changeset(runner_id)
        |> Repo.update!()

      # Mark the run as in_progress if it's still queued
      run = Repo.get!(Run, task.run_id)

      if run.status == "queued" do
        run
        |> Run.status_changeset("in_progress", started_at: DateTime.utc_now() |> DateTime.truncate(:second))
        |> Repo.update!()
      end

      updated_task
    end)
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
    case Repo.get_by(TaskStep, task_id: task_id, step_number: attrs[:step_number] || attrs["step_number"]) do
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
