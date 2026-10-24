defmodule JutsuWeb.Auth.TokenRevocation do
  @moduledoc """
  Handles token revocation using Redis for storing blacklisted tokens.
  """

  alias Jutsu.Redis

  @doc """
  Revokes a token by storing its JTI (JWT ID) in Redis.
  """
  def revoke_token(token, exp) do
    with {:ok, %{"jti" => jti}} <- extract_jti(token) do
      now = System.system_time(:second)
      ttl = max(exp - now, 0) + 60
      Redis.command(["SETEX", "revoked:#{jti}", ttl, "1"])
    end
  end

  @doc """
  Checks if a token is revoked by looking up its JTI in Redis.
  Returns {:ok, false} if not revoked, {:ok, true} if revoked.
  """
  def revoked?(token) do
    with {:ok, %{"jti" => jti}} <- extract_jti(token) do
      jti_revoked?(jti)
    else
      {:error, reason} -> {:error, reason}
      _ -> {:ok, false}
    end
  end

  @doc """
  Checks if a token is revoked by JTI directly.
  Returns {:ok, false} if not revoked, {:ok, true} if revoked.
  """
  def jti_revoked?(jti) do
    case Redis.command(["GET", "revoked:#{jti}"]) do
      {:ok, nil} -> {:ok, false}
      {:ok, _} -> {:ok, true}
      {:error, _} -> {:error, :revocation_unavailable}
    end
  end

  @doc """
  Revokes all tokens for a specific user.
  """
  def revoke_user_tokens(user_id) do
    # Store user revocation with 7 days TTL (max refresh token lifetime)
    ttl = 7 * 24 * 60 * 60
    Redis.command(["SETEX", "revoked_user:#{user_id}", ttl, "1"])
  end

  @doc """
  Check if all tokens for a user have been revoked.
  """
  def user_tokens_revoked?(user_id) do
    case Redis.command(["GET", "revoked_user:#{user_id}"]) do
      {:ok, nil} -> {:ok, false}
      {:ok, _} -> {:ok, true}
      {:error, _} -> {:error, :revocation_unavailable}
    end
  end

  defp extract_jti(token) do
    Guardian.decode_and_verify(JutsuWeb.Auth.Guardian, token)
  end
end
