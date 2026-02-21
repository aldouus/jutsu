defmodule Jutsu.Repo.Migrations.CreateActionTables do
  use Ecto.Migration

  def change do
    # Registered runner instances
    create table(:action_runners, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :uuid, :string, null: false
      add :name, :string, null: false
      add :token_hash, :binary, null: false
      add :token_salt, :binary, null: false
      add :labels, {:array, :string}, default: []
      add :version, :string
      add :status, :string, null: false, default: "offline"
      add :last_online_at, :utc_datetime
      add :ephemeral, :boolean, default: false
      add :owner_type, :string, null: false
      add :owner_id, :binary_id

      timestamps(type: :utc_datetime)
    end

    create unique_index(:action_runners, [:uuid])
    create index(:action_runners, [:owner_type, :owner_id])
    create index(:action_runners, [:status])

    create constraint(:action_runners, :action_runners_status_check,
      check: "status in ('offline','idle','active')"
    )

    create constraint(:action_runners, :action_runners_owner_type_check,
      check: "owner_type in ('system','repository','user')"
    )

    # One-time registration tokens
    create table(:action_runner_tokens, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :token_hash, :binary, null: false
      add :owner_type, :string, null: false
      add :owner_id, :binary_id
      add :created_by_id, references(:users, on_delete: :delete_all, type: :binary_id)
      add :used_at, :utc_datetime
      add :expires_at, :utc_datetime, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:action_runner_tokens, [:owner_type, :owner_id])
    create index(:action_runner_tokens, [:created_by_id])

    # Workflow executions
    create table(:action_runs, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :repository_id, references(:repositories, on_delete: :delete_all, type: :binary_id),
        null: false
      add :workflow_id, :string, null: false
      add :run_number, :integer, null: false
      add :title, :string
      add :status, :string, null: false, default: "queued"
      add :event, :string, null: false
      add :ref, :string
      add :sha, :string
      add :trigger_actor_id, references(:users, on_delete: :nilify_all, type: :binary_id)
      add :event_payload, :map, default: %{}
      add :started_at, :utc_datetime
      add :completed_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create unique_index(:action_runs, [:repository_id, :workflow_id, :run_number])
    create index(:action_runs, [:repository_id])
    create index(:action_runs, [:status])
    create index(:action_runs, [:trigger_actor_id])

    create constraint(:action_runs, :action_runs_status_check,
      check: "status in ('queued','in_progress','success','failure','cancelled')"
    )

    # Individual jobs within a run
    create table(:action_tasks, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :run_id, references(:action_runs, on_delete: :delete_all, type: :binary_id),
        null: false
      add :job_id, :string, null: false
      add :name, :string, null: false
      add :status, :string, null: false, default: "queued"
      add :runner_id, references(:action_runners, on_delete: :nilify_all, type: :binary_id)
      add :labels, {:array, :string}, default: []
      add :needs, {:array, :string}, default: []
      add :workflow_payload, :binary
      add :context_payload, :map, default: %{}
      add :result_outputs, :map, default: %{}
      add :log_length, :integer, default: 0
      add :started_at, :utc_datetime
      add :completed_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:action_tasks, [:run_id])
    create index(:action_tasks, [:runner_id])
    create index(:action_tasks, [:status])

    create constraint(:action_tasks, :action_tasks_status_check,
      check: "status in ('queued','in_progress','success','failure','cancelled','skipped')"
    )

    # Step state within a task
    create table(:action_task_steps, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :task_id, references(:action_tasks, on_delete: :delete_all, type: :binary_id),
        null: false
      add :step_number, :integer, null: false
      add :name, :string, null: false
      add :status, :string, null: false, default: "queued"
      add :log_index, :integer, default: 0
      add :log_length, :integer, default: 0
      add :started_at, :utc_datetime
      add :completed_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:action_task_steps, [:task_id])
    create unique_index(:action_task_steps, [:task_id, :step_number])

    create constraint(:action_task_steps, :action_task_steps_status_check,
      check: "status in ('queued','in_progress','success','failure','cancelled','skipped')"
    )

    # Log lines
    create table(:action_task_logs, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :task_id, references(:action_tasks, on_delete: :delete_all, type: :binary_id),
        null: false
      add :line_number, :integer, null: false
      add :timestamp, :utc_datetime
      add :content, :text, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:action_task_logs, [:task_id, :line_number])
    create unique_index(:action_task_logs, [:task_id, :line_number], name: :action_task_logs_task_line_unique)

    # Encrypted secrets per scope
    create table(:action_secrets, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :encrypted_value, :binary, null: false
      add :encryption_iv, :binary, null: false
      add :owner_type, :string, null: false
      add :owner_id, :binary_id
      add :created_by_id, references(:users, on_delete: :nilify_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create unique_index(:action_secrets, [:owner_type, :owner_id, :name],
      name: :action_secrets_scope_name_unique
    )

    create constraint(:action_secrets, :action_secrets_owner_type_check,
      check: "owner_type in ('system','repository','user')"
    )

    # Non-secret config variables per scope
    create table(:action_variables, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :value, :text, null: false
      add :owner_type, :string, null: false
      add :owner_id, :binary_id

      timestamps(type: :utc_datetime)
    end

    create unique_index(:action_variables, [:owner_type, :owner_id, :name],
      name: :action_variables_scope_name_unique
    )

    create constraint(:action_variables, :action_variables_owner_type_check,
      check: "owner_type in ('system','repository','user')"
    )

    # Global monotonic counter for polling optimization
    create table(:action_tasks_version, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :version, :bigint, null: false, default: 0
    end

    # Seed with initial row
    execute(
      "INSERT INTO action_tasks_version (id, version) VALUES (gen_random_uuid(), 0)",
      "DELETE FROM action_tasks_version"
    )
  end
end
