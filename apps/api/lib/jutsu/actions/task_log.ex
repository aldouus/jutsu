defmodule Jutsu.Actions.TaskLog do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "action_task_logs" do
    field :line_number, :integer
    field :timestamp, :utc_datetime
    field :content, :string

    belongs_to :task, Jutsu.Actions.Task

    timestamps(type: :utc_datetime)
  end

  def changeset(log, attrs) do
    log
    |> cast(attrs, [:task_id, :line_number, :timestamp, :content])
    |> validate_required([:task_id, :line_number, :content])
    |> unique_constraint([:task_id, :line_number], name: :action_task_logs_task_line_unique)
  end
end
