defmodule Jutsu.Actions.Workers.WorkflowDispatchWorker do
  use Oban.Worker,
    queue: :actions,
    max_attempts: 3,
    unique: [period: 30, fields: [:args], keys: [:repository_id, :workflow_file, :sha]]

  require Logger
  alias Jutsu.Actions.{Runs, Tasks, WorkflowParser}

  @impl Oban.Worker
  def perform(%Oban.Job{args: args}) do
    %{
      "repository_id" => repository_id,
      "workflow_file" => workflow_file,
      "workflow_content" => workflow_content,
      "event" => event,
      "ref" => ref,
      "sha" => sha,
      "actor_id" => actor_id,
      "event_payload" => event_payload
    } = args

    repository = Jutsu.Repo.get(Jutsu.Repos.Repository, repository_id)

    if is_nil(repository) do
      Logger.info("Repository #{repository_id} no longer exists, skipping workflow dispatch")
      :ok
    else
      dispatch_workflow(
        repository,
        workflow_file,
        workflow_content,
        event,
        ref,
        sha,
        actor_id,
        event_payload
      )
    end
  end

  defp dispatch_workflow(
         repository,
         workflow_file,
         workflow_content,
         event,
         ref,
         sha,
         actor_id,
         event_payload
       ) do
    case WorkflowParser.parse(workflow_content) do
      {:ok, workflow} ->
        run_number = Runs.next_run_number(repository.id, workflow_file)
        title = WorkflowParser.workflow_name(workflow)

        case Runs.create_run(%{
               repository_id: repository.id,
               workflow_id: workflow_file,
               run_number: run_number,
               title: title,
               status: "queued",
               event: event,
               ref: ref,
               sha: sha,
               trigger_actor_id: actor_id,
               event_payload: event_payload
             }) do
          {:ok, run} ->
            cancelled = Runs.cancel_superseded_runs(repository.id, workflow_file, run.id)

            if cancelled > 0 do
              Logger.info("Cancelled #{cancelled} superseded run(s) for #{workflow_file}")
            end

            create_tasks(run, repository, workflow, workflow_content, event, ref, sha, actor_id)
            Tasks.increment_tasks_version()

            Logger.info(
              "Created action run ##{run_number} for #{workflow_file} in #{repository.url}"
            )

            :ok

          {:error, changeset} ->
            Logger.error("Failed to create run: #{inspect(changeset.errors)}")
            {:error, :run_creation_failed}
        end

      {:error, reason} ->
        Logger.error("Failed to parse workflow #{workflow_file}: #{inspect(reason)}")
        {:error, :parse_error}
    end
  end

  defp create_tasks(run, repository, workflow, raw_yaml, event, ref, sha, actor_id) do
    jobs = WorkflowParser.extract_jobs(workflow)

    actor = if actor_id, do: Jutsu.Accounts.get_user(actor_id), else: nil

    context = build_actions_context(repository, run, event, ref, sha, actor)

    workflow_with_checkout = inject_checkout_steps(workflow, repository, sha)

    for job <- jobs do
      job_yaml =
        case WorkflowParser.single_job_yaml(workflow_with_checkout, job.job_id) do
          nil -> raw_yaml
          yaml -> yaml
        end

      Logger.debug("workflow_payload for #{job.job_id}:\n#{job_yaml}")

      labels =
        case job.runs_on do
          label when is_binary(label) -> [label]
          labels when is_list(labels) -> labels
          _ -> ["self-hosted"]
        end

      Tasks.create_task(%{
        run_id: run.id,
        job_id: job.job_id,
        name: job.name,
        status: "queued",
        labels: labels,
        needs: job.needs,
        workflow_payload: job_yaml,
        context_payload: context
      })
    end
  end

  defp inject_checkout_steps(workflow, repository, sha) do
    jobs = Map.get(workflow, "jobs", %{})
    server_url = docker_accessible_url()
    clone_url = "#{server_url}/#{repository.url}.git"

    updated_jobs =
      Map.new(jobs, fn {job_id, job_config} ->
        steps = Map.get(job_config, "steps", [])

        # Remove any existing checkout actions (they would try to download from GitHub)
        steps = Enum.reject(steps, &checkout_action?/1)

        checkout_step = checkout_step(clone_url, sha)

        {job_id, Map.put(job_config, "steps", [checkout_step | steps])}
      end)

    Map.put(workflow, "jobs", updated_jobs)
  end

  defp checkout_step(clone_url, sha) do
    %{
      "name" => "Checkout",
      "env" => %{
        "JUTSU_CLONE_URL" => clone_url || "",
        "JUTSU_SHA" => sha || ""
      },
      "run" =>
        "git clone -- \"$JUTSU_CLONE_URL\" .\n" <>
          "if [ -n \"$JUTSU_SHA\" ]; then git checkout --detach \"$JUTSU_SHA\"; fi"
    }
  end

  defp checkout_action?(%{"uses" => uses}) when is_binary(uses) do
    String.starts_with?(uses, "actions/checkout")
  end

  defp checkout_action?(_), do: false

  defp docker_accessible_url do
    actions = Application.get_env(:jutsu, :actions) || []

    cond do
      url = present_clone_url(actions[:clone_base_url]) ->
        url

      url = https_only_clone_url() ->
        url

      true ->
        http_config = JutsuWeb.Endpoint.config(:http) |> List.wrap() |> Enum.into(%{})
        port = http_config[:port] || 4000
        "http://host.docker.internal:#{port}"
    end
  end

  defp present_clone_url(url) when is_binary(url) and url != "", do: url
  defp present_clone_url(_), do: nil

  defp https_only_clone_url do
    case {JutsuWeb.Endpoint.config(:https), JutsuWeb.Endpoint.config(:http)} do
      {https, http} when is_list(https) and http in [nil, false] ->
        "https://host.docker.internal:#{https[:port] || 443}"

      _ ->
        nil
    end
  end

  defp build_actions_context(repository, run, event, ref, sha, actor) do
    owner =
      if repository.owner_user_id do
        case Jutsu.Accounts.get_user(repository.owner_user_id) do
          nil -> %{username: "unknown"}
          user -> user
        end
      else
        %{username: "unknown"}
      end

    server_url = docker_accessible_url()

    %{
      "github" => %{
        "action" => "",
        "actor" => (actor && actor.username) || "unknown",
        "actor_id" => (actor && actor.id) || "",
        "api_url" => "#{server_url}/api",
        "event" => run.event_payload || %{},
        "event_name" => event,
        "job" => "",
        "ref" => ref,
        "repository" => repository.url,
        "repository_id" => repository.id,
        "repository_owner" => owner.username,
        "run_id" => run.id,
        "run_number" => run.run_number,
        "server_url" => server_url,
        "sha" => sha || "",
        "workflow" => run.workflow_id
      }
    }
  end
end
