defmodule Jutsu.Actions.Run do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "action_runs" do
    field :workflow_id, :string
    field :run_number, :integer
    field :title, :string
    field :status, :string, default: "queued"
    field :event, :string
    field :ref, :string
    field :sha, :string
    field :event_payload, :map, default: %{}
    field :started_at, :utc_datetime
    field :completed_at, :utc_datetime

    belongs_to :repository, Jutsu.Repos.Repository
    belongs_to :trigger_actor, Jutsu.Accounts.User

    has_many :tasks, Jutsu.Actions.Task

    timestamps(type: :utc_datetime)
  end

  @statuses ~w(queued in_progress success failure cancelled)

  def changeset(run, attrs) do
    run
    |> cast(attrs, [:repository_id, :workflow_id, :run_number, :title, :status, :event, :ref, :sha, :trigger_actor_id, :event_payload, :started_at, :completed_at])
    |> validate_required([:repository_id, :workflow_id, :run_number, :event])
    |> validate_inclusion(:status, @statuses)
    |> unique_constraint([:repository_id, :workflow_id, :run_number])
  end

  def status_changeset(run, status, opts \\ []) do
    attrs = %{status: status}
    attrs = if opts[:started_at], do: Map.put(attrs, :started_at, opts[:started_at]), else: attrs
    attrs = if opts[:completed_at], do: Map.put(attrs, :completed_at, opts[:completed_at]), else: attrs

    run
    |> cast(attrs, [:status, :started_at, :completed_at])
    |> validate_inclusion(:status, @statuses)
  end
end
