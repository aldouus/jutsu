defmodule Jutsu.Actions.ConnectRPC.Handler do
  @moduledoc false

  import Plug.Conn
  require Logger

  alias Jutsu.Actions.ConnectRPC.{Auth, Protobuf, Messages}
  alias Jutsu.Actions.{Runners, Tasks, Crypto, Secrets}

  @rpc_routes %{
    # PingService
    "/api/actions/ping.v1.PingService/Ping" => :ping,
    # RunnerService
    "/api/actions/runner.v1.RunnerService/Register" => :register,
    "/api/actions/runner.v1.RunnerService/Declare" => :declare,
    "/api/actions/runner.v1.RunnerService/FetchTask" => :fetch_task,
    "/api/actions/runner.v1.RunnerService/UpdateTask" => :update_task,
    "/api/actions/runner.v1.RunnerService/UpdateLog" => :update_log
  }

  @unauthenticated_rpcs [:ping, :register]

  def init(opts), do: opts

  def call(conn, _opts) do
    path = conn.request_path

    case Map.get(@rpc_routes, path) do
      nil ->
        conn |> send_proto_error(404, "unknown RPC method")

      rpc ->
        handle_rpc(conn, rpc)
    end
  end

  defp handle_rpc(conn, rpc) when rpc in @unauthenticated_rpcs do
    with {:ok, body} <- read_body_safe(conn) do
      dispatch(conn, rpc, body, nil)
    end
  end

  defp handle_rpc(conn, rpc) do
    with {:ok, body} <- read_body_safe(conn),
         {:ok, runner} <- Auth.authenticate_runner(conn) do
      Runners.update_runner_status(runner, "active")
      dispatch(conn, rpc, body, runner)
    else
      {:error, :missing_credentials} ->
        conn |> send_proto_error(401, "missing runner credentials")

      {:error, :not_found} ->
        conn |> send_proto_error(401, "unknown runner")

      {:error, :invalid_token} ->
        conn |> send_proto_error(401, "invalid runner token")
    end
  end

  # Ping

  defp dispatch(conn, :ping, body, _runner) do
    with {:ok, req} <- Protobuf.decode_request(body, Messages.PingRequest) do
      resp = %Messages.PingResponse{data: req.data}
      send_proto_response(conn, resp)
    else
      _ -> send_proto_error(conn, 400, "invalid request")
    end
  end

  # Register

  defp dispatch(conn, :register, body, _runner) do
    with {:ok, req} <- Protobuf.decode_request(body, Messages.RegisterRequest),
         {:ok, reg_token} <- Runners.consume_registration_token(req.token) do
      runner_uuid = Crypto.generate_runner_uuid()
      raw_token = Crypto.generate_token_hex()
      {token_hash, token_salt} = Crypto.hash_token(raw_token)

      runner_attrs = %{
        uuid: runner_uuid,
        name: req.name,
        token_hash: token_hash,
        token_salt: token_salt,
        labels: req.labels,
        version: req.version,
        status: "idle",
        ephemeral: req.ephemeral || false,
        owner_type: reg_token.owner_type,
        owner_id: reg_token.owner_id,
        last_online_at: DateTime.utc_now() |> DateTime.truncate(:second)
      }

      case Runners.create_runner(runner_attrs) do
        {:ok, runner} ->
          resp = %Messages.RegisterResponse{
            runner: %Messages.RunnerMsg{
              id: 0,
              uuid: runner.uuid,
              token: raw_token,
              name: runner.name,
              status: Messages.runner_status_to_int(runner.status),
              labels: runner.labels,
              version: runner.version || "",
              ephemeral: runner.ephemeral
            }
          }

          send_proto_response(conn, resp)

        {:error, changeset} ->
          Logger.error("Failed to create runner: #{inspect(changeset.errors)}")
          send_proto_error(conn, 500, "failed to create runner")
      end
    else
      {:error, :invalid_token} ->
        send_proto_error(conn, 401, "invalid registration token")

      {:error, :already_used} ->
        send_proto_error(conn, 401, "registration token already used")

      {:error, :expired} ->
        send_proto_error(conn, 401, "registration token expired")

      _ ->
        send_proto_error(conn, 400, "invalid request")
    end
  end

  # Declare

  defp dispatch(conn, :declare, body, runner) do
    with {:ok, req} <- Protobuf.decode_request(body, Messages.DeclareRequest) do
      {:ok, updated} = Runners.declare_runner(runner, %{labels: req.labels, version: req.version})

      resp = %Messages.DeclareResponse{
        runner: %Messages.RunnerMsg{
          id: 0,
          uuid: updated.uuid,
          name: updated.name,
          status: Messages.runner_status_to_int(updated.status),
          labels: updated.labels,
          version: updated.version || "",
          ephemeral: updated.ephemeral
        }
      }

      send_proto_response(conn, resp)
    else
      _ -> send_proto_error(conn, 400, "invalid request")
    end
  end

  # FetchTask

  defp dispatch(conn, :fetch_task, body, runner) do
    with {:ok, req} <- Protobuf.decode_request(body, Messages.FetchTaskRequest) do
      case Tasks.fetch_task_for_runner(runner, req.tasks_version) do
        {:ok, nil, version} ->
          resp = %Messages.FetchTaskResponse{task: nil, tasks_version: version}
          send_proto_response(conn, resp)

        {:ok, task, version} ->
          case Secrets.fetch_decrypted_secrets("repository", task.run.repository_id) do
            {:ok, secrets} ->
              payload = task.workflow_payload || <<>>

              Logger.info(
                "FetchTask: assigning task=#{task.id} job=#{task.job_id} runner=#{runner.id} " <>
                  "payload_size=#{byte_size(payload)}"
              )

              variables =
                Jutsu.Actions.Variables.get_variables_map("repository", task.run.repository_id)

              needs_map =
                case task.needs do
                  [] ->
                    %{}

                  need_job_ids ->
                    sibling_tasks = Tasks.list_tasks_by_run(task.run_id)

                    Map.new(need_job_ids, fn job_id ->
                      dep = Enum.find(sibling_tasks, &(&1.job_id == job_id))

                      need = %Messages.TaskNeed{
                        outputs: (dep && dep.result_outputs) || %{},
                        result: Messages.status_to_result((dep && dep.status) || "success")
                      }

                      {job_id, need}
                    end)
                end

              task_msg = %Messages.TaskMsg{
                id: task_id_to_int(task.id),
                workflow_payload: task.workflow_payload || <<>>,
                context: Messages.to_proto_struct(task.context_payload),
                secrets: secrets,
                needs: needs_map,
                vars: variables
              }

              resp = %Messages.FetchTaskResponse{task: task_msg, tasks_version: version}
              send_proto_response(conn, resp)

            {:error, _} ->
              send_proto_error(conn, 503, "secrets unavailable")
          end

        {:error, :secrets_unavailable} ->
          send_proto_error(conn, 503, "secrets unavailable")
      end
    else
      _ -> send_proto_error(conn, 400, "invalid request")
    end
  end

  # UpdateTask

  defp dispatch(conn, :update_task, body, runner) do
    with {:ok, req} <- Protobuf.decode_request(body, Messages.UpdateTaskRequest),
         %{state: %{id: task_id_int} = state} <- req,
         task_id when not is_nil(task_id) <- int_to_task_id(task_id_int) do
      task = Tasks.get_task(task_id)

      cond do
        is_nil(task) ->
          send_proto_error(conn, 404, "task not found")

        not Tasks.runner_owns_task?(runner, task) ->
          send_proto_error(conn, 403, "task not assigned to this runner")

        true ->
          now = DateTime.utc_now() |> DateTime.truncate(:second)

          step_summary =
            (state.steps || [])
            |> Enum.map(fn s -> "step#{s.id}=result:#{s.result}" end)
            |> Enum.join(", ")

          Logger.info(
            "UpdateTask: task=#{task_id} task_result=#{state.result} steps=[#{step_summary}]"
          )

          task_status =
            cond do
              state.result == 0 and state.started_at -> "in_progress"
              state.result == 0 -> task.status
              true -> Messages.result_to_status(state.result)
            end

          completed_at =
            if task_status in ["success", "failure", "cancelled", "skipped"] do
              Messages.timestamp_to_datetime(state.stopped_at) || now
            else
              nil
            end

          started_at = Messages.timestamp_to_datetime(state.started_at) || task.started_at

          Tasks.update_task_status(task, %{
            status: task_status,
            result_outputs: Map.merge(task.result_outputs || %{}, req.outputs || %{}),
            started_at: started_at,
            completed_at: completed_at
          })

          step_names = extract_step_names(task)

          for step <- state.steps || [] do
            step_status =
              cond do
                step.result == 0 and step.started_at -> "in_progress"
                step.result == 0 -> "queued"
                true -> Messages.result_to_status(step.result)
              end

            name = Map.get(step_names, step.id, "Step #{step.id}")

            Tasks.upsert_task_step(task_id, %{
              step_number: step.id,
              name: name,
              status: step_status,
              log_index: step.log_index,
              log_length: step.log_length,
              started_at: Messages.timestamp_to_datetime(step.started_at),
              completed_at: Messages.timestamp_to_datetime(step.stopped_at)
            })
          end

          # Check if run is complete
          if task_status in ["success", "failure", "cancelled", "skipped"] do
            Logger.info("Task #{task_id} finished with status=#{task_status}")
            Tasks.maybe_complete_run(task.run_id)
          end

          resp = %Messages.UpdateTaskResponse{
            state: state,
            sent_outputs: Map.keys(req.outputs || %{})
          }

          send_proto_response(conn, resp)
      end
    else
      nil -> send_proto_error(conn, 404, "task not found")
      _ -> send_proto_error(conn, 400, "invalid request")
    end
  end

  # UpdateLog

  defp dispatch(conn, :update_log, body, runner) do
    with {:ok, req} <- Protobuf.decode_request(body, Messages.UpdateLogRequest),
         task_id when not is_nil(task_id) <- int_to_task_id(req.task_id) do
      task = Tasks.get_task(task_id)

      cond do
        is_nil(task) ->
          send_proto_error(conn, 404, "task not found")

        not Tasks.runner_owns_task?(runner, task) ->
          send_proto_error(conn, 403, "task not assigned to this runner")

        true ->
          secrets = load_secrets_for_task(task_id)

          rows =
            req.rows
            |> Enum.with_index(req.index)
            |> Enum.map(fn {row, idx} ->
              %{
                line_number: idx,
                timestamp: Messages.timestamp_to_datetime(row.time),
                content: mask_secrets(row.content, secrets)
              }
            end)

          {:ok, _count} = Tasks.append_logs(task_id, rows)

          ack_index = req.index + length(rows)
          resp = %Messages.UpdateLogResponse{ack_index: ack_index}
          send_proto_response(conn, resp)
      end
    else
      nil -> send_proto_error(conn, 404, "task not found")
      _ -> send_proto_error(conn, 400, "invalid request")
    end
  end

  defp extract_step_names(%{workflow_payload: payload, job_id: job_id})
       when is_binary(payload) and byte_size(payload) > 0 do
    case YamlElixir.read_from_string(payload) do
      {:ok, workflow} ->
        jobs = Map.get(workflow, "jobs", %{})
        job = Map.get(jobs, job_id, %{})
        steps = Map.get(job, "steps", [])

        steps
        |> Enum.with_index()
        |> Map.new(fn {step_config, idx} ->
          name =
            Map.get(step_config, "name") ||
              step_run_summary(step_config) ||
              "Step #{idx}"

          {idx, name}
        end)

      _ ->
        %{}
    end
  end

  defp extract_step_names(_task), do: %{}

  defp step_run_summary(%{"run" => run}) when is_binary(run) do
    run |> String.split("\n") |> hd() |> String.slice(0, 60)
  end

  defp step_run_summary(%{"uses" => uses}) when is_binary(uses), do: uses
  defp step_run_summary(_), do: nil

  # Helpers

  defp read_body_safe(conn) do
    case read_body(conn) do
      {:ok, body, _conn} -> {:ok, body}
      {:more, _body, _conn} -> {:error, :body_too_large}
      {:error, reason} -> {:error, reason}
    end
  end

  defp send_proto_response(conn, response) do
    body = Protobuf.encode_response(response)

    conn
    |> put_resp_header("content-type", "application/proto")
    |> send_resp(200, body)
  end

  defp send_proto_error(conn, status, message) do
    conn
    |> put_resp_content_type("application/json")
    |> send_resp(status, Jason.encode!(%{"code" => status, "message" => message}))
  end

  defp task_id_to_int(uuid) when is_binary(uuid) do
    Jutsu.Actions.Crypto.uuid_to_int_id(uuid)
  end

  defp int_to_task_id(int_id) do
    case Jutsu.Actions.Tasks.get_task_by_int_id(int_id) do
      nil -> nil
      task -> task.id
    end
  end

  defp load_secrets_for_task(task_id) do
    task = Tasks.get_task(task_id)

    if task do
      task = Jutsu.Repo.preload(task, :run)
      Secrets.get_decrypted_secrets("repository", task.run.repository_id)
    else
      Logger.warning(
        "load_secrets_for_task: task not found for id #{task_id}, skipping secret masking"
      )

      %{}
    end
  end

  defp mask_secrets(content, secrets) when map_size(secrets) == 0, do: content

  defp mask_secrets(content, secrets) do
    Enum.reduce(secrets, content, fn
      {_name, value}, acc when not is_binary(value) -> acc
      {_name, value}, acc when byte_size(value) == 0 -> acc
      {_name, value}, acc -> String.replace(acc, value, "***")
    end)
  end
end
