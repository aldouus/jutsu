defmodule Jutsu.Actions.Workers.RunTimeoutWorker do
  use Oban.Worker, queue: :actions, max_attempts: 1

  require Logger

  @impl Oban.Worker
  def perform(_job) do
    count = Jutsu.Actions.Tasks.cancel_stale_runs()

    if count > 0 do
      Logger.info("Cancelled #{count} stale action runs")
    end

    :ok
  end
end
