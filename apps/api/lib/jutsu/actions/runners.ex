defmodule Jutsu.Actions.Runners do
  import Ecto.Query
  alias Jutsu.Repo
  alias Jutsu.Actions.{Runner, RunnerToken, Crypto}

  # Runner CRUD

  def list_runners(opts \\ %{}) do
    import Jutsu.Pagination

    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from(r in Runner,
        order_by: [desc: r.inserted_at, desc: r.id],
        limit: ^(limit + 1)
      )

    base =
      case Map.get(opts, "owner_type") do
        nil -> base
        type -> from(r in base, where: r.owner_type == ^type)
      end

    base =
      case Map.get(opts, "owner_id") do
        nil -> base
        id -> from(r in base, where: r.owner_id == ^id)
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

      next_cursor =
        encode_cursor(%{"inserted_at" => DateTime.to_iso8601(last.inserted_at), "id" => last.id})

      %{entries: page, next_cursor: next_cursor}
    else
      %{entries: results, next_cursor: nil}
    end
  end

  def get_runner(id), do: Repo.get(Runner, id)
  def get_runner!(id), do: Repo.get!(Runner, id)

  def get_runner_by_uuid(uuid) do
    Repo.get_by(Runner, uuid: uuid)
  end

  def create_runner(attrs) do
    %Runner{}
    |> Runner.changeset(attrs)
    |> Repo.insert()
  end

  def update_runner(%Runner{} = runner, attrs) do
    runner
    |> Runner.changeset(attrs)
    |> Repo.update()
  end

  def update_runner_status(%Runner{} = runner, status) do
    runner
    |> Runner.status_changeset(%{
      status: status,
      last_online_at: DateTime.utc_now() |> DateTime.truncate(:second)
    })
    |> Repo.update()
  end

  def declare_runner(%Runner{} = runner, attrs) do
    runner
    |> Runner.declare_changeset(attrs)
    |> Repo.update()
  end

  def delete_runner(%Runner{} = runner) do
    Repo.delete(runner)
  end

  def verify_runner(uuid, token) do
    case get_runner_by_uuid(uuid) do
      nil ->
        {:error, :not_found}

      runner ->
        if Crypto.verify_token(token, runner.token_hash, runner.token_salt) do
          {:ok, runner}
        else
          {:error, :invalid_token}
        end
    end
  end

  def mark_stale_runners_offline(threshold_minutes \\ 5) do
    threshold = DateTime.utc_now() |> DateTime.add(-threshold_minutes * 60, :second)

    from(r in Runner,
      where: r.status != "offline",
      where: r.last_online_at < ^threshold or is_nil(r.last_online_at)
    )
    |> Repo.update_all(set: [status: "offline"])
  end

  # Registration tokens

  def create_registration_token(attrs) do
    raw_token = Crypto.generate_token_hex()
    hash = :crypto.hash(:sha256, raw_token)

    result =
      %RunnerToken{}
      |> RunnerToken.changeset(
        Map.merge(attrs, %{
          token_hash: hash,
          expires_at:
            DateTime.utc_now() |> DateTime.add(3600, :second) |> DateTime.truncate(:second)
        })
      )
      |> Repo.insert()

    case result do
      {:ok, token_record} -> {:ok, token_record, raw_token}
      {:error, changeset} -> {:error, changeset}
    end
  end

  def verify_registration_token(raw_token) do
    now = DateTime.utc_now()
    hash = :crypto.hash(:sha256, raw_token)

    case Repo.get_by(RunnerToken, token_hash: hash) do
      nil ->
        {:error, :invalid_token}

      %RunnerToken{used_at: used_at} when not is_nil(used_at) ->
        {:error, :already_used}

      %RunnerToken{expires_at: expires_at} = token ->
        if DateTime.compare(expires_at, now) == :gt do
          {:ok, token}
        else
          {:error, :expired}
        end
    end
  end

  def use_registration_token(%RunnerToken{} = token) do
    token
    |> RunnerToken.use_changeset()
    |> Repo.update()
  end

  def consume_registration_token(raw_token) when is_binary(raw_token) do
    now = DateTime.utc_now() |> DateTime.truncate(:second)
    hash = :crypto.hash(:sha256, raw_token)

    {count, tokens} =
      from(t in RunnerToken,
        where: t.token_hash == ^hash,
        where: is_nil(t.used_at),
        where: t.expires_at > ^now,
        select: t
      )
      |> Repo.update_all(set: [used_at: now])

    case {count, tokens} do
      {1, [token]} ->
        {:ok, token}

      {0, _} ->
        case Repo.get_by(RunnerToken, token_hash: hash) do
          nil -> {:error, :invalid_token}
          %RunnerToken{used_at: used_at} when not is_nil(used_at) -> {:error, :already_used}
          _ -> {:error, :expired}
        end
    end
  end
end
