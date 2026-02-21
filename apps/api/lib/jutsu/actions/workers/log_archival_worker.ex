defmodule Jutsu.Actions.Workers.LogArchivalWorker do
  use Oban.Worker, queue: :actions, max_attempts: 1

  require Logger
  import Ecto.Query

  @impl Oban.Worker
  def perform(_job) do
    threshold = DateTime.utc_now() |> DateTime.add(-30 * 24 * 3600, :second)

    {count, _} =
      from(l in Jutsu.Actions.TaskLog,
        join: t in Jutsu.Actions.Task,
        on: t.id == l.task_id,
        join: r in Jutsu.Actions.Run,
        on: r.id == t.run_id,
        where: r.completed_at < ^threshold
      )
      |> Jutsu.Repo.delete_all()

    if count > 0 do
      Logger.info("Archived (deleted) #{count} old action log lines")
    end

    :ok
  end
end
