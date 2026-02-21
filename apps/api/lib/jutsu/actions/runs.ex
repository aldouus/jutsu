defmodule Jutsu.Actions.Runs do
  import Ecto.Query
  alias Jutsu.Repo
  alias Jutsu.Actions.Run

  def list_runs(opts \\ %{}) do
    import Jutsu.Pagination

    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from(r in Run,
        order_by: [desc: r.inserted_at, desc: r.id],
        limit: ^(limit + 1)
      )

    base =
      case Map.get(opts, "repository_id") do
        nil -> base
        id -> from(r in base, where: r.repository_id == ^id)
      end

    base =
      case Map.get(opts, "status") do
        nil -> base
        status -> from(r in base, where: r.status == ^status)
      end

    base =
      case Map.get(opts, "workflow_id") do
        nil -> base
        wf -> from(r in base, where: r.workflow_id == ^wf)
      end

    base =
      case cursor do
        %{"inserted_at" => ts, "id" => id} ->
          dt = DateTime.from_iso8601(ts) |> elem(1)
          from(r in base, where: r.inserted_at < ^dt or (r.inserted_at == ^dt and r.id < ^id))
        _ ->
          base
      end

    results = Repo.all(base)

    if length(results) > limit do
      page = Enum.take(results, limit)
      last = List.last(page)
      next_cursor = encode_cursor(%{"inserted_at" => DateTime.to_iso8601(last.inserted_at), "id" => last.id})
      %{entries: page, next_cursor: next_cursor}
    else
      %{entries: results, next_cursor: nil}
    end
  end

  def get_run(id), do: Repo.get(Run, id)
  def get_run!(id), do: Repo.get!(Run, id)

  def get_run_with_tasks(id) do
    Run
    |> Repo.get(id)
    |> Repo.preload(:tasks)
  end

  def create_run(attrs) do
    %Run{}
    |> Run.changeset(attrs)
    |> Repo.insert()
  end

  def next_run_number(repository_id, workflow_id) do
    from(r in Run,
      where: r.repository_id == ^repository_id and r.workflow_id == ^workflow_id,
      select: coalesce(max(r.run_number), 0)
    )
    |> Repo.one()
    |> Kernel.+(1)
  end

  def update_run_status(%Run{} = run, status, opts \\ []) do
    run
    |> Run.status_changeset(status, opts)
    |> Repo.update()
  end

  def cancel_run(%Run{} = run) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    update_run_status(run, "cancelled", completed_at: now)
  end

  def list_runs_by_repository(repository_id) do
    from(r in Run, where: r.repository_id == ^repository_id, order_by: [desc: r.run_number])
    |> Repo.all()
  end

  def cancel_superseded_runs(repository_id, workflow_id, exclude_run_id) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)

    runs =
      from(r in Run,
        where: r.repository_id == ^repository_id,
        where: r.workflow_id == ^workflow_id,
        where: r.status in ["queued", "in_progress"],
        where: r.id != ^exclude_run_id
      )
      |> Repo.all()

    for run <- runs do
      run |> Run.status_changeset("cancelled", completed_at: now) |> Repo.update()

      from(t in Jutsu.Actions.Task,
        where: t.run_id == ^run.id and t.status in ["queued", "in_progress"]
      )
      |> Repo.update_all(set: [status: "cancelled", completed_at: now])
    end

    length(runs)
  end
end
