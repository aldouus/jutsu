defmodule Jutsu.Actions.Task do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "action_tasks" do
    field :job_id, :string
    field :name, :string
    field :status, :string, default: "queued"
    field :labels, {:array, :string}, default: []
    field :needs, {:array, :string}, default: []
    field :workflow_payload, :binary
    field :context_payload, :map, default: %{}
    field :result_outputs, :map, default: %{}
    field :log_length, :integer, default: 0
    field :int_id, :integer
    field :started_at, :utc_datetime
    field :completed_at, :utc_datetime

    belongs_to :run, Jutsu.Actions.Run
    belongs_to :runner, Jutsu.Actions.Runner

    has_many :steps, Jutsu.Actions.TaskStep
    has_many :logs, Jutsu.Actions.TaskLog

    timestamps(type: :utc_datetime)
  end

  @statuses ~w(queued in_progress success failure cancelled skipped)

  def changeset(task, attrs) do
    task
    |> cast(attrs, [:run_id, :job_id, :name, :status, :runner_id, :labels, :needs, :workflow_payload, :context_payload, :result_outputs, :log_length, :int_id, :started_at, :completed_at])
    |> validate_required([:run_id, :job_id, :name])
    |> validate_inclusion(:status, @statuses)
  end

  def assign_changeset(task, runner_id) do
    task
    |> change(%{
      runner_id: runner_id,
      status: "in_progress",
      started_at: DateTime.utc_now() |> DateTime.truncate(:second)
    })
  end

  def status_changeset(task, attrs) do
    task
    |> cast(attrs, [:status, :result_outputs, :log_length, :completed_at])
    |> validate_inclusion(:status, @statuses)
  end
end
