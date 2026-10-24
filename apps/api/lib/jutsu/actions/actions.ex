defmodule Jutsu.Actions do
  @moduledoc false

  # Runners
  defdelegate list_runners(opts \\ %{}), to: Jutsu.Actions.Runners
  defdelegate get_runner(id), to: Jutsu.Actions.Runners
  defdelegate get_runner!(id), to: Jutsu.Actions.Runners
  defdelegate get_runner_by_uuid(uuid), to: Jutsu.Actions.Runners
  defdelegate create_runner(attrs), to: Jutsu.Actions.Runners
  defdelegate update_runner(runner, attrs), to: Jutsu.Actions.Runners
  defdelegate update_runner_status(runner, status), to: Jutsu.Actions.Runners
  defdelegate declare_runner(runner, attrs), to: Jutsu.Actions.Runners
  defdelegate delete_runner(runner), to: Jutsu.Actions.Runners
  defdelegate verify_runner(uuid, token), to: Jutsu.Actions.Runners
  defdelegate create_registration_token(attrs), to: Jutsu.Actions.Runners
  defdelegate verify_registration_token(raw_token), to: Jutsu.Actions.Runners
  defdelegate use_registration_token(token), to: Jutsu.Actions.Runners
  defdelegate consume_registration_token(raw_token), to: Jutsu.Actions.Runners

  # Runs
  defdelegate list_runs(opts \\ %{}), to: Jutsu.Actions.Runs
  defdelegate get_run(id), to: Jutsu.Actions.Runs
  defdelegate get_run!(id), to: Jutsu.Actions.Runs
  defdelegate get_run_with_tasks(id), to: Jutsu.Actions.Runs
  defdelegate create_run(attrs), to: Jutsu.Actions.Runs
  defdelegate next_run_number(repository_id, workflow_id), to: Jutsu.Actions.Runs
  defdelegate update_run_status(run, status, opts \\ []), to: Jutsu.Actions.Runs
  defdelegate cancel_run(run), to: Jutsu.Actions.Runs

  # Tasks
  defdelegate list_tasks_by_run(run_id, opts \\ []), to: Jutsu.Actions.Tasks
  defdelegate get_task(id), to: Jutsu.Actions.Tasks
  defdelegate get_task!(id), to: Jutsu.Actions.Tasks
  defdelegate get_task_with_steps(id), to: Jutsu.Actions.Tasks
  defdelegate create_task(attrs), to: Jutsu.Actions.Tasks
  defdelegate update_task_status(task, attrs), to: Jutsu.Actions.Tasks
  defdelegate fetch_task_for_runner(runner, tasks_version), to: Jutsu.Actions.Tasks
  defdelegate maybe_complete_run(run_id), to: Jutsu.Actions.Tasks
  defdelegate upsert_task_step(task_id, attrs), to: Jutsu.Actions.Tasks
  defdelegate append_logs(task_id, rows), to: Jutsu.Actions.Tasks
  defdelegate list_logs(task_id, opts \\ %{}), to: Jutsu.Actions.Tasks
  defdelegate get_tasks_version(), to: Jutsu.Actions.Tasks
  defdelegate increment_tasks_version(), to: Jutsu.Actions.Tasks

  # Secrets
  defdelegate list_secrets(owner_type, owner_id), to: Jutsu.Actions.Secrets
  defdelegate create_secret(attrs), to: Jutsu.Actions.Secrets
  defdelegate delete_secret(owner_type, owner_id, name), to: Jutsu.Actions.Secrets
  defdelegate get_decrypted_secrets(owner_type, owner_id), to: Jutsu.Actions.Secrets

  # Variables
  defdelegate list_variables(owner_type, owner_id), to: Jutsu.Actions.Variables
  defdelegate get_variable(owner_type, owner_id, name), to: Jutsu.Actions.Variables
  defdelegate create_variable(attrs), to: Jutsu.Actions.Variables
  defdelegate update_variable(variable, attrs), to: Jutsu.Actions.Variables
  defdelegate delete_variable(owner_type, owner_id, name), to: Jutsu.Actions.Variables
  defdelegate get_variables_map(owner_type, owner_id), to: Jutsu.Actions.Variables
end
