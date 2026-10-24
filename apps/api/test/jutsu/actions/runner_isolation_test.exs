defmodule Jutsu.Actions.RunnerIsolationTest do
  use Jutsu.DataCase

  alias Jutsu.Actions.{Crypto, Runners, Runs, Tasks}
  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  test "a repository runner cannot fetch another repository's queued task" do
    user = user_fixture()
    repo_a = repo(user, "iso-a")
    repo_b = repo(user, "iso-b")
    runner_a = runner_for(repo_a, ["self-hosted"])
    runner_b = runner_for(repo_b, ["self-hosted"])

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
        labels: ["self-hosted"]
      })

    Tasks.increment_tasks_version()

    assert {:ok, nil, _version} = Tasks.fetch_task_for_runner(runner_a, 0)
    assert {:ok, assigned, _version} = Tasks.fetch_task_for_runner(runner_b, 0)
    assert assigned.id == task.id
    assert assigned.runner_id == runner_b.id
    refute Tasks.runner_owns_task?(runner_a, assigned)
    assert Tasks.runner_owns_task?(runner_b, assigned)
  end

  test "one registration token can be consumed only once under concurrency" do
    user = user_fixture()
    repo = repo(user, "iso-token")

    {:ok, _record, raw} =
      Runners.create_registration_token(%{
        owner_type: "repository",
        owner_id: repo.id,
        created_by_id: user.id
      })

    results =
      1..2
      |> Enum.map(fn _ -> Task.async(fn -> Runners.consume_registration_token(raw) end) end)
      |> Enum.map(&Task.await/1)

    assert Enum.count(results, &match?({:ok, _}, &1)) == 1
    assert Enum.count(results, &match?({:error, :already_used}, &1)) == 1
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

  defp runner_for(repo, labels) do
    {hash, salt} = Crypto.hash_token(Crypto.generate_token_hex())

    {:ok, runner} =
      Runners.create_runner(%{
        uuid: Crypto.generate_runner_uuid(),
        name: "runner-#{repo.name}",
        token_hash: hash,
        token_salt: salt,
        labels: labels,
        owner_type: "repository",
        owner_id: repo.id
      })

    runner
  end
end
