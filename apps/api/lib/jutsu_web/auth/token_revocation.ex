defmodule JutsuWeb.Auth.TokenRevocation do
  @moduledoc """
  Handles token revocation using Redis for storing blacklisted tokens.
  """

  alias Jutsu.Redis

  def revoke_token(token, exp) do
    with {:ok, %{"jti" => jti}} <- extract_jti(token) do
      revoke_jti(jti, exp)
    end
  end

  def revoke_jti(jti, exp) do
    now = System.system_time(:second)
    ttl = max(exp - now, 0) + 60
    Redis.command(["SETEX", "revoked:#{jti}", ttl, "1"])
  end

  def consume_jti(jti, exp) do
    now = System.system_time(:second)
    ttl = max(exp - now, 0) + 60

    case Redis.command(["SET", "revoked:#{jti}", "1", "EX", ttl, "NX"]) do
      {:ok, "OK"} -> :ok
      {:ok, nil} -> {:error, :token_revoked}
      {:error, _} -> {:error, :revocation_unavailable}
    end
  end

  def jti_revoked?(jti) do
    case Redis.command(["GET", "revoked:#{jti}"]) do
      {:ok, nil} -> {:ok, false}
      {:ok, _} -> {:ok, true}
      {:error, _} -> {:error, :revocation_unavailable}
    end
  end

  def revoke_user_tokens(user_id, cutoff \\ nil) do
    ttl = 7 * 24 * 60 * 60
    cutoff = cutoff || System.system_time(:second)
    Redis.command(["SETEX", "revoked_user:#{user_id}", ttl, Integer.to_string(cutoff)])
  end

  def user_token_cutoff(user_id) do
    case Redis.command(["GET", "revoked_user:#{user_id}"]) do
      {:ok, nil} ->
        {:ok, nil}

      {:ok, value} ->
        case Integer.parse(to_string(value)) do
          {cutoff, _} -> {:ok, cutoff}
          :error -> {:ok, 0}
        end

      {:error, _} ->
        {:error, :revocation_unavailable}
    end
  end

  defp extract_jti(token) do
    Guardian.decode_and_verify(JutsuWeb.Auth.Guardian, token)
  end
end
