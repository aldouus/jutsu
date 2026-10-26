defmodule Jutsu.Actions.WorkflowSecurityTest do
  use Jutsu.DataCase

  alias Jutsu.Actions.Workers.WorkflowDispatchWorker
  import Jutsu.AccountsFixtures
  import Jutsu.ReposFixtures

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
    refute payload =~ ~s(git checkout -- "$JUTSU_SHA")
    assert payload =~ "JUTSU_SHA"
    assert payload =~ "git checkout --detach"
    assert payload =~ sha
    assert payload =~ "git clone --"
  end
end
