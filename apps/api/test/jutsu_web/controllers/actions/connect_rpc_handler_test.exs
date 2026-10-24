defmodule JutsuWeb.ConnectRPCHandlerTest do
  use JutsuWeb.ConnCase

  alias Jutsu.Actions.{Crypto, Runners, Runs, Tasks}
  alias Jutsu.Actions.ConnectRPC.{Messages, Protobuf}
  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  test "UpdateTask and UpdateLog reject a runner that does not own the task" do
    user = user_fixture()
    repo_a = repo(user, "rpc-a")
    repo_b = repo(user, "rpc-b")
    {runner_a, token_a} = runner_for(repo_a)
    {runner_b, _token_b} = runner_for(repo_b)

    {:ok, run} =
      Runs.create_run(%{
        repository_id: repo_b.id,
        workflow_id: "ci.yml",
        run_number: 1,
        title: "ci",
        event: "push",
        status: "queued"
      })

    {:ok, task} =
      Tasks.create_task(%{
        run_id: run.id,
        job_id: "build",
        name: "build",
        status: "queued",
        labels: ["self-hosted"],
        runner_id: runner_b.id
      })

    update_body =
      Protobuf.encode_response(%Messages.UpdateTaskRequest{
        state: %Messages.TaskState{id: task.int_id, result: 1, steps: []},
        outputs: %{}
      })

    update_conn =
      build_conn()
      |> put_req_header("content-type", "application/proto")
      |> put_req_header("x-runner-uuid", runner_a.uuid)
      |> put_req_header("x-runner-token", token_a)
      |> post("/api/actions/runner.v1.RunnerService/UpdateTask", update_body)

    assert update_conn.status == 403

    log_body =
      Protobuf.encode_response(%Messages.UpdateLogRequest{
        task_id: task.int_id,
        index: 0,
        rows: [%Messages.LogRow{content: "forged"}],
        no_more: true
      })

    log_conn =
      build_conn()
      |> put_req_header("content-type", "application/proto")
      |> put_req_header("x-runner-uuid", runner_a.uuid)
      |> put_req_header("x-runner-token", token_a)
      |> post("/api/actions/runner.v1.RunnerService/UpdateLog", log_body)

    assert log_conn.status == 403
  end

  test "a second Register with the same token is rejected" do
    user = user_fixture()
    repo = repo(user, "rpc-tok")

    {:ok, _record, raw} =
      Runners.create_registration_token(%{
        owner_type: "repository",
        owner_id: repo.id,
        created_by_id: user.id
      })

    body =
      Protobuf.encode_response(%Messages.RegisterRequest{
        name: "once",
        token: raw,
        labels: ["self-hosted"]
      })

    first =
      build_conn()
      |> put_req_header("content-type", "application/proto")
      |> post("/api/actions/runner.v1.RunnerService/Register", body)

    second =
      build_conn()
      |> put_req_header("content-type", "application/proto")
      |> post("/api/actions/runner.v1.RunnerService/Register", body)

    assert first.status == 200
    assert second.status == 401
  end

  defp repo(user, prefix) do
    n = System.unique_integer([:positive])

    repository_fixture(%{
      name: "#{prefix}-#{n}",
      url: "#{user.username}/#{prefix}-#{n}",
      owner_user_id: user.id,
      visibility: :private
    })
  end

  defp runner_for(repo) do
    raw = Crypto.generate_token_hex()
    {hash, salt} = Crypto.hash_token(raw)

    {:ok, runner} =
      Runners.create_runner(%{
        uuid: Crypto.generate_runner_uuid(),
        name: "runner-#{repo.name}",
        token_hash: hash,
        token_salt: salt,
        labels: ["self-hosted"],
        owner_type: "repository",
        owner_id: repo.id
      })

    {runner, raw}
  end
end
