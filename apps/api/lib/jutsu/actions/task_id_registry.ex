defmodule Jutsu.Actions.TaskIdRegistry do
  @moduledoc false

  use GenServer

  @table :action_task_id_map

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, [], name: __MODULE__)
  end

  def put(int_id, uuid) do
    :ets.insert(@table, {int_id, uuid})
  end

  def get(int_id) do
    case :ets.lookup(@table, int_id) do
      [{^int_id, uuid}] -> uuid
      [] -> nil
    end
  end

  @impl true
  def init(_) do
    :ets.new(@table, [:set, :public, :named_table])
    {:ok, %{}}
  end
end
