defmodule Jutsu.SSH.Daemon do
  @moduledoc """
  GenServer that wraps :ssh.daemon/3 for the SSH Git server.
  Starts the SSH daemon on the configured port with publickey-only auth.
  Returns :ignore when SSH_ENABLED=false.
  """

  use GenServer
  require Logger

  @auth_table :jutsu_ssh_auth
  @per_user_limit 100

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Store the authenticated user for a connection handler pid.
  `is_auth_key/3` runs in the SSH connection handler process,
  so `self()` there is the same pid as `connection_ref` in channel callbacks.
  """
  def put_authenticated_user(connection_pid, user) do
    :ets.insert(@auth_table, {connection_pid, user})
  end

  @doc """
  Look up the authenticated user for a connection.
  """
  def get_authenticated_user(connection_ref) do
    case :ets.lookup(@auth_table, connection_ref) do
      [{_, user}] -> {:ok, user}
      [] -> :error
    end
  end

  @doc """
  Remove the authenticated user entry.
  """
  def clear_authenticated_user(connection_ref) do
    :ets.delete(@auth_table, connection_ref)
  end

  @doc """
  Count active sessions for a given user ID.
  """
  def count_user_sessions(user_id) do
    :ets.foldl(
      fn {_pid, user}, acc ->
        if user.id == user_id, do: acc + 1, else: acc
      end,
      0,
      @auth_table
    )
  end

  @doc """
  Check whether a user has room for another session.
  """
  def user_session_allowed?(user_id) do
    count_user_sessions(user_id) < @per_user_limit
  end

  @impl true
  def init(_opts) do
    ssh_config = Application.get_env(:jutsu, :ssh, [])

    if ssh_config[:enabled] == false do
      Logger.info("SSH daemon disabled")
      :ignore
    else
      :ets.new(@auth_table, [:named_table, :public, :set])

      port = ssh_config[:port] || 2222
      max_sessions = ssh_config[:max_sessions] || 100_000

      host_key_dir = Jutsu.SSH.HostKeys.ensure_host_keys()

      daemon_opts = [
        system_dir: String.to_charlist(host_key_dir),
        key_cb: {Jutsu.SSH.KeyAuth, []},
        ssh_cli: {Jutsu.SSH.Cli, []},
        shell: :disabled,
        max_sessions: max_sessions,
        parallel_login: true,
        idle_time: 120_000,
        negotiation_timeout: 30_000,
        auth_methods: ~c"publickey",
        id_string: :random
      ]

      case :ssh.daemon(port, daemon_opts) do
        {:ok, daemon_ref} ->
          Logger.info("SSH daemon started on port #{port}")
          {:ok, %{daemon_ref: daemon_ref, port: port}}

        {:error, reason} ->
          Logger.error("Failed to start SSH daemon: #{inspect(reason)}")
          {:stop, reason}
      end
    end
  end

  @impl true
  def terminate(_reason, %{daemon_ref: daemon_ref}) do
    :ssh.stop_daemon(daemon_ref)
    :ok
  end

  def terminate(_reason, _state), do: :ok
end
