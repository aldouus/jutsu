defmodule Jutsu.Actions.WorkflowSecurityTest do
  use Jutsu.DataCase

  alias Jutsu.Actions.WorkflowParser
  alias Jutsu.Actions.Workers.WorkflowDispatchWorker
  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

  test "path globs with nested quantifiers do not hang" do
    workflow = %{"on" => %{"push" => %{"paths" => ["(a+)+*"]}}}
    data = %{ref: "refs/heads/main", changed_files: [String.duplicate("a", 40)]}

    {micros, result} = :timer.tc(fn -> WorkflowParser.matches_event?(workflow, "push", data) end)

    assert is_boolean(result)
    assert micros < 100_000
  end

  test "path globs with regex metacharacters do not crash" do
    workflow = %{"on" => %{"push" => %{"paths" => ["([*"]}}}
    data = %{ref: "refs/heads/main", changed_files: ["foo"]}

    assert is_boolean(WorkflowParser.matches_event?(workflow, "push", data))
  end

  test "checkout keeps tls on and does not interpolate sha into a shell string" do
    user = user_fixture()
    n = System.unique_integer([:positive])

    repo =
      repository_fixture(%{
        name: "wf-#{n}",
        url: "#{user.username}/wf-#{n}",
        owner_user_id: user.id,
        visibility: :private
      })

    sha = "abc123; echo PWNED"

    assert :ok =
             WorkflowDispatchWorker.perform(%Oban.Job{
               args: %{
                 "repository_id" => repo.id,
                 "workflow_file" => "ci.yml",
                 "workflow_content" => """
                 name: ci
                 on: push
                 jobs:
                   build:
                     runs-on: self-hosted
                     steps:
                       - run: echo hi
                 """,
                 "event" => "push",
                 "ref" => "refs/heads/main; wget evil",
                 "sha" => sha,
                 "actor_id" => user.id,
                 "event_payload" => %{"ref" => "refs/heads/main; wget evil"}
               }
             })

    task =
      Jutsu.Repo.one!(
        from(t in Jutsu.Actions.Task,
          join: r in assoc(t, :run),
          where: r.repository_id == ^repo.id,
          limit: 1
        )
      )

    payload = task.workflow_payload
    refute payload =~ "sslVerify"
    refute payload =~ "git checkout #{sha}"
    assert payload =~ "JUTSU_SHA"
    assert payload =~ "git checkout --"
    assert payload =~ sha
    assert payload =~ "git clone --"
  end
end
