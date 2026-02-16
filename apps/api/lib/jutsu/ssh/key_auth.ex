defmodule Jutsu.SSH.KeyAuth do
  @moduledoc """
  SSH server key API callback module.
  Implements :ssh_server_key_api behavior for publickey authentication.

  Users connect as `git@hostname` (like GitHub). Identity is determined
  entirely by the SSH key, not the SSH username.
  """

  @behaviour :ssh_server_key_api

  require Logger

  alias Jutsu.Accounts
  alias Jutsu.Accounts.SSHKey

  @impl true
  def host_key(algorithm, opts) do
    :ssh_file.host_key(algorithm, opts)
  end

  @impl true
  def is_auth_key(public_key, _username, _opts) do
    peer_ip = peer_ip_string()

    case Jutsu.SSH.RateLimit.check_auth(peer_ip) do
      :ok ->
        case authenticate_key(public_key) do
          {:ok, user} ->
            if Jutsu.SSH.Daemon.user_session_allowed?(user.id) do
              Jutsu.SSH.RateLimit.reset_auth(peer_ip)
              Jutsu.SSH.Daemon.put_authenticated_user(self(), user)
              true
            else
              Logger.warning("SSH session limit reached for user #{user.username}")
              false
            end

          :error ->
            Logger.debug("SSH auth failed from #{peer_ip}")
            false
        end

      {:error, :rate_limited} ->
        Logger.warning("SSH auth rate limited for IP #{peer_ip}")
        false
    end
  end

  defp authenticate_key(public_key) do
    key_blob = encode_public_key_blob(public_key)

    case key_blob do
      nil ->
        :error

      blob ->
        fingerprint = SSHKey.compute_fingerprint(blob)

        case Accounts.get_ssh_key_by_fingerprint(fingerprint) do
          %SSHKey{user: user} = ssh_key when not is_nil(user) ->
            Task.start(fn -> Accounts.update_ssh_key_last_used(ssh_key) end)
            {:ok, user}

          _ ->
            :error
        end
    end
  end

  defp peer_ip_string do
    try do
      case :ssh.connection_info(self(), [:peer]) do
        [{:peer, {address, _port}}] -> format_ip(address)
        _ -> unique_fallback_key()
      end
    catch
      _, _ -> unique_fallback_key()
    end
  end

  defp unique_fallback_key do
    "unknown:#{inspect(self())}"
  end

  defp format_ip({a, b, c, d}), do: "#{a}.#{b}.#{c}.#{d}"

  defp format_ip({a, b, c, d, e, f, g, h}),
    do: Enum.map_join([a, b, c, d, e, f, g, h], ":", &Integer.to_string(&1, 16))

  defp format_ip(other), do: "unknown:#{inspect(other)}"

  defp encode_public_key_blob(key) do
    try do
      :ssh_file.encode(key, :ssh2_pubkey)
    rescue
      _ -> encode_fallback(key)
    catch
      _, _ -> encode_fallback(key)
    end
  end

  defp encode_fallback(key) do
    try do
      apply(:public_key, :ssh_encode, [[{key, []}], :ssh2_pubkey])
    rescue
      _ -> nil
    catch
      _, _ -> nil
    end
  end
end
