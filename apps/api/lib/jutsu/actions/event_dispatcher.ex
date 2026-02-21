defmodule Jutsu.Actions.EventDispatcher do
  @moduledoc false

  require Logger
  alias Jutsu.Actions.Workers.WorkflowDispatchWorker

  def dispatch_push(repository, refs, pusher_id) do
    repo_path = Jutsu.Git.Storage.repo_path(repository.url)

    for ref <- List.wrap(refs) do
      sha = resolve_ref_sha(repo_path, ref)
      workflow_files = list_workflow_files(repo_path, sha || "HEAD")

      for {filename, content} <- workflow_files do
        case Jutsu.Actions.WorkflowParser.parse(content) do
          {:ok, workflow} ->
            if Jutsu.Actions.WorkflowParser.matches_event?(workflow, "push", %{ref: ref}) do
              Logger.info("Dispatching workflow #{filename} for push to #{ref} in #{repository.url}")

              WorkflowDispatchWorker.new(%{
                "repository_id" => repository.id,
                "workflow_file" => filename,
                "workflow_content" => content,
                "event" => "push",
                "ref" => ref,
                "sha" => sha,
                "actor_id" => pusher_id,
                "event_payload" => %{
                  "ref" => ref,
                  "before" => "0000000000000000000000000000000000000000",
                  "after" => sha
                }
              })
              |> Oban.insert()
            end

          {:error, reason} ->
            Logger.warning("Failed to parse workflow #{filename}: #{inspect(reason)}")
        end
      end
    end

    :ok
  end

  def dispatch_pull_request(repository, pull_request, action, actor_id) do
    repo_path = Jutsu.Git.Storage.repo_path(repository.url)
    sha = pull_request.head_sha || resolve_ref_sha(repo_path, pull_request.source_ref || "HEAD")
    workflow_files = list_workflow_files(repo_path, sha || "HEAD")

    for {filename, content} <- workflow_files do
      case Jutsu.Actions.WorkflowParser.parse(content) do
        {:ok, workflow} ->
          if Jutsu.Actions.WorkflowParser.matches_event?(workflow, "pull_request", %{action: action}) do
            Logger.info("Dispatching workflow #{filename} for pull_request #{action} in #{repository.url}")

            WorkflowDispatchWorker.new(%{
              "repository_id" => repository.id,
              "workflow_file" => filename,
              "workflow_content" => content,
              "event" => "pull_request",
              "ref" => pull_request.source_ref || "refs/pull/#{pull_request.number}/head",
              "sha" => sha,
              "actor_id" => actor_id,
              "event_payload" => %{
                "action" => action,
                "number" => pull_request.number,
                "pull_request" => %{
                  "head" => %{"sha" => sha, "ref" => pull_request.source_ref},
                  "base" => %{"ref" => pull_request.target_ref}
                }
              }
            })
            |> Oban.insert()
          end

        {:error, reason} ->
          Logger.warning("Failed to parse workflow #{filename}: #{inspect(reason)}")
      end
    end

    :ok
  end

  defp list_workflow_files(repo_path, tree_ref) do
    case System.cmd("git", ["ls-tree", "-r", "--name-only", tree_ref, ".jutsu/workflows/"],
           cd: repo_path,
           stderr_to_stdout: true
         ) do
      {output, 0} ->
        output
        |> String.split("\n", trim: true)
        |> Enum.filter(&(String.ends_with?(&1, ".yml") or String.ends_with?(&1, ".yaml")))
        |> Enum.map(fn path ->
          case System.cmd("git", ["show", "#{tree_ref}:#{path}"], cd: repo_path, stderr_to_stdout: true) do
            {content, 0} -> {Path.basename(path), content}
            _ -> nil
          end
        end)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  defp resolve_ref_sha(repo_path, ref) do
    case System.cmd("git", ["rev-parse", ref], cd: repo_path, stderr_to_stdout: true) do
      {sha, 0} -> String.trim(sha)
      _ -> nil
    end
  end
end
