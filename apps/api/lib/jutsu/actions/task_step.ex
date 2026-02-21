defmodule Jutsu.Actions.TaskStep do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "action_task_steps" do
    field :step_number, :integer
    field :name, :string
    field :status, :string, default: "queued"
    field :log_index, :integer, default: 0
    field :log_length, :integer, default: 0
    field :started_at, :utc_datetime
    field :completed_at, :utc_datetime

    belongs_to :task, Jutsu.Actions.Task

    timestamps(type: :utc_datetime)
  end

  @statuses ~w(queued in_progress success failure cancelled skipped)

  def changeset(step, attrs) do
    step
    |> cast(attrs, [:task_id, :step_number, :name, :status, :log_index, :log_length, :started_at, :completed_at])
    |> validate_required([:task_id, :step_number, :name])
    |> validate_inclusion(:status, @statuses)
    |> unique_constraint([:task_id, :step_number])
  end

  def status_changeset(step, attrs) do
    step
    |> cast(attrs, [:status, :log_index, :log_length, :started_at, :completed_at])
    |> validate_inclusion(:status, @statuses)
  end
end
