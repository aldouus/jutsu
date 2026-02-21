defmodule Jutsu.Actions.Workers.RunnerHealthWorker do
  use Oban.Worker, queue: :actions, max_attempts: 1

  require Logger

  @impl Oban.Worker
  def perform(_job) do
    {count, _} = Jutsu.Actions.Runners.mark_stale_runners_offline()

    if count > 0 do
      Logger.info("Marked #{count} stale runners as offline")
    end

    :ok
  end
end
