defmodule Jutsu.SSH.Cli do
  @moduledoc """
  SSH CLI callback module for handling Git operations over SSH.
  Implements the :ssh_server_channel behavior to handle exec requests
  and pipe data between the SSH channel and Git processes.

  The authenticated user is retrieved from an ETS table populated by
  KeyAuth during the SSH handshake. Git processes are spawned via
  Port with spawn_executable (no shell), preventing command injection.
  Shell access is always rejected.
  """

  @behaviour :ssh_server_channel

  require Logger

  @idle_timeout :timer.minutes(30)
  @max_timeout :timer.hours(6)

  defstruct [
    :channel_id,
    :connection_ref,
    :user,
    :git_port,
    :git_cmd,
    :repository,
    :timeout_ref,
    :max_timeout_ref
  ]

  @impl true
  def init([]) do
    {:ok, %__MODULE__{}}
  end

  @impl true
  def handle_msg({:ssh_channel_up, channel_id, connection_ref}, state) do
    user =
      case Jutsu.SSH.Daemon.get_authenticated_user(connection_ref) do
        {:ok, user} -> user
        :error -> nil
      end

    {:ok, %{state | channel_id: channel_id, connection_ref: connection_ref, user: user}}
  end

  def handle_msg({:ssh_cm, connection_ref, {:exec, channel_id, want_reply, command}}, state) do
    command_str = to_string(command)

    Logger.debug("SSH exec: #{command_str} from #{inspect(state.user && state.user.username)}")

    if want_reply do
      :ssh_connection.reply_request(connection_ref, want_reply, :success, channel_id)
    end

    case state.user do
      nil ->
        send_error_and_close(connection_ref, channel_id, "authentication required\n")
        {:ok, state}

      user ->
        do_handle_exec(connection_ref, channel_id, command_str, user, state)
    end
  end

  def handle_msg({:ssh_cm, _connection_ref, {:data, _channel_id, 0, data}}, state) do
    if state.git_port do
      Port.command(state.git_port, data)
    end

    {:ok, reset_idle_timeout(state)}
  end

  # Don't close the port on EOF — git uses pkt-line framing, not EOF, to
  # signal completion. Closing early prevents exit_status delivery.
  def handle_msg({:ssh_cm, _connection_ref, {:eof, _channel_id}}, state) do
    {:ok, state}
  end

  def handle_msg({:ssh_cm, connection_ref, {:pty, channel_id, want_reply, _term}}, state) do
    if want_reply do
      :ssh_connection.reply_request(connection_ref, want_reply, :failure, channel_id)
    end

    {:ok, state}
  end

  def handle_msg({:ssh_cm, connection_ref, {:shell, channel_id, want_reply}}, state) do
    if want_reply do
      :ssh_connection.reply_request(connection_ref, want_reply, :failure, channel_id)
    end

    msg =
      case state.user do
        %{username: name} ->
          "Hi there, #{name}! You've successfully authenticated, but Jutsu does not provide shell access.\r\n"

        _ ->
          "Jutsu does not provide shell access.\r\n"
      end

    :ssh_connection.send(connection_ref, channel_id, 1, msg)
    :ssh_connection.send_eof(connection_ref, channel_id)
    :ssh_connection.exit_status(connection_ref, channel_id, 1)
    :ssh_connection.close(connection_ref, channel_id)
    {:ok, state}
  end

  def handle_msg({:ssh_cm, connection_ref, {:env, channel_id, want_reply, _var, _val}}, state) do
    if want_reply do
      :ssh_connection.reply_request(connection_ref, want_reply, :success, channel_id)
    end

    {:ok, state}
  end

  def handle_msg({:ssh_cm, _connection_ref, {:window_adjust, _channel_id, _bytes}}, state) do
    {:ok, state}
  end

  def handle_msg({port, {:data, data}}, state) when is_port(port) do
    if state.connection_ref && state.channel_id do
      :ssh_connection.send(state.connection_ref, state.channel_id, data)
    end

    {:ok, reset_idle_timeout(state)}
  end

  def handle_msg({port, {:exit_status, exit_code}}, state) when is_port(port) do
    cancel_timeout(state.timeout_ref)
    cancel_timeout(state.max_timeout_ref)

    if state.connection_ref && state.channel_id do
      :ssh_connection.send_eof(state.connection_ref, state.channel_id)
      :ssh_connection.exit_status(state.connection_ref, state.channel_id, exit_code)
      :ssh_connection.close(state.connection_ref, state.channel_id)
    end

    if exit_code == 0 && state.git_cmd == "git-receive-pack" && state.repository do
      %{repository_id: state.repository.id, pusher_id: state.user && state.user.id}
      |> Jutsu.Git.RepoSyncWorker.new()
      |> Oban.insert()
    end

    {:stop, state.channel_id,
     %{
       state
       | git_port: nil,
         git_cmd: nil,
         repository: nil,
         timeout_ref: nil,
         max_timeout_ref: nil
     }}
  end

  def handle_msg(:idle_timeout, state) do
    Logger.warning(
      "SSH git operation idle timeout for #{inspect(state.user && state.user.username)}"
    )

    kill_git_and_close(state, "operation timed out (no data received)\n")
  end

  def handle_msg(:max_timeout, state) do
    Logger.warning(
      "SSH git operation hit max duration for #{inspect(state.user && state.user.username)}"
    )

    kill_git_and_close(state, "operation exceeded maximum duration\n")
  end

  def handle_msg(_msg, state) do
    {:ok, state}
  end

  @impl true
  def handle_ssh_msg(msg, state) do
    handle_msg(msg, state)
  end

  @impl true
  def terminate(_reason, state) do
    cancel_timeout(state.timeout_ref)
    cancel_timeout(state.max_timeout_ref)

    if state.git_port && Port.info(state.git_port) do
      Port.close(state.git_port)
    end

    if state.repository && state.git_cmd == "git-receive-pack" do
      Jutsu.Git.Storage.clean_tmp_packs(state.repository.url)
    end

    if state.connection_ref do
      Jutsu.SSH.Daemon.clear_authenticated_user(state.connection_ref)
    end

    :ok
  end

  defp do_handle_exec(connection_ref, channel_id, command_str, user, state) do
    case Jutsu.SSH.GitShell.parse_git_command(command_str) do
      {:ok, git_cmd, repo_url} ->
        case run_git_command(git_cmd, repo_url, user) do
          {:ok, port, cmd, repository, timeout_ref, max_timeout_ref} ->
            {:ok,
             %{
               state
               | git_port: port,
                 git_cmd: cmd,
                 repository: repository,
                 timeout_ref: timeout_ref,
                 max_timeout_ref: max_timeout_ref
             }}

          {:error, msg} ->
            send_error_and_close(connection_ref, channel_id, msg)
            {:ok, state}
        end

      :error ->
        help_msg =
          "Hi there, #{user.username}! You've successfully authenticated, but Jutsu does not provide shell access.\r\n" <>
            "Use: git clone git@hostname:owner/repo.git\r\n"

        :ssh_connection.send(connection_ref, channel_id, 1, help_msg)
        :ssh_connection.send_eof(connection_ref, channel_id)
        :ssh_connection.exit_status(connection_ref, channel_id, 0)
        :ssh_connection.close(connection_ref, channel_id)
        {:ok, state}
    end
  end

  defp send_error_and_close(connection_ref, channel_id, msg) do
    :ssh_connection.send(connection_ref, channel_id, 1, msg)
    :ssh_connection.send_eof(connection_ref, channel_id)
    :ssh_connection.exit_status(connection_ref, channel_id, 1)
    :ssh_connection.close(connection_ref, channel_id)
  end

  defp run_git_command(git_cmd, repo_url, user) do
    alias Jutsu.Git.Storage
    alias Jutsu.Repos

    with {:ok, repository} <- fetch_repo(Repos, repo_url),
         :ok <- authorize(user, repository, git_cmd),
         :ok <- check_rate_limit(user, git_cmd),
         {:ok, executable} <- find_executable(git_cmd) do
      repo_path = Storage.repo_path(repository.url)

      port =
        Port.open(
          {:spawn_executable, executable},
          [:binary, :exit_status, {:args, [repo_path]}]
        )

      timeout_ref = Process.send_after(self(), :idle_timeout, @idle_timeout)
      max_timeout_ref = Process.send_after(self(), :max_timeout, @max_timeout)

      {:ok, port, git_cmd, repository, timeout_ref, max_timeout_ref}
    end
  end

  defp fetch_repo(repos, url) do
    case repos.get_repository_by_url(url) do
      nil -> {:error, "repository not found\n"}
      repo -> {:ok, repo}
    end
  end

  defp authorize(user, repository, git_cmd) do
    authorized =
      case git_cmd do
        "git-upload-pack" ->
          Jutsu.RBAC.user_has_any_repo_role?(user.id, repository.id) or
            Jutsu.RBAC.user_is_repo_collaborator?(user.id, repository.id)

        "git-receive-pack" ->
          Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) or
            user.id == repository.owner_user_id or
            Jutsu.RBAC.user_can_write_repo?(user.id, repository.id)
      end

    if authorized, do: :ok, else: {:error, "permission denied\n"}
  end

  defp check_rate_limit(user, git_cmd) do
    action = if git_cmd == "git-upload-pack", do: :fetch, else: :push

    case Jutsu.SSH.RateLimit.check_operation(user.id, action) do
      :ok -> :ok
      {:error, :rate_limited} -> {:error, "rate limit exceeded, try again later\n"}
    end
  end

  defp find_executable(git_cmd) do
    case System.find_executable(git_cmd) do
      nil -> {:error, "#{git_cmd} not found on server\n"}
      path -> {:ok, path}
    end
  end

  defp cancel_timeout(nil), do: :ok

  defp kill_git_and_close(state, message) do
    cancel_timeout(state.timeout_ref)
    cancel_timeout(state.max_timeout_ref)

    if state.git_port && Port.info(state.git_port) do
      Port.close(state.git_port)
    end

    if state.repository do
      Jutsu.Git.Storage.clean_tmp_packs(state.repository.url)
    end

    if state.connection_ref && state.channel_id do
      send_error_and_close(state.connection_ref, state.channel_id, message)
    end

    {:stop, state.channel_id,
     %{
       state
       | git_port: nil,
         git_cmd: nil,
         repository: nil,
         timeout_ref: nil,
         max_timeout_ref: nil
     }}
  end

  defp cancel_timeout(ref) do
    Process.cancel_timer(ref)

    receive do
      msg when msg in [:idle_timeout, :max_timeout] -> :ok
    after
      0 -> :ok
    end
  end

  defp reset_idle_timeout(state) do
    cancel_timeout(state.timeout_ref)
    ref = Process.send_after(self(), :idle_timeout, @idle_timeout)
    %{state | timeout_ref: ref}
  end
end
