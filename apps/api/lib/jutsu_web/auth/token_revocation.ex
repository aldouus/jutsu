defmodule JutsuWeb.Auth.TokenRevocation do
  @moduledoc """
  Handles token revocation using Redis for storing blacklisted tokens.
  """

  @doc """
  Revokes a token by storing its JTI (JWT ID) in Redis.
  """
  def revoke_token(token, exp) do
    with {:ok, %{"jti" => jti}} <- extract_jti(token),
         {:ok, redis_url} <- get_redis_url(),
         {:ok, conn} <- Redix.start_link(redis_url) do
      # Time until token expires plus buffer
      now = System.system_time(:second)
      ttl = max(exp - now, 0) + 60

      result = Redix.command(conn, ["SETEX", "revoked:#{jti}", ttl, "1"])
      Redix.stop(conn)
      result
    else
      {:error, reason} -> {:error, reason}
      _ -> {:error, :invalid_token}
    end
  end

  @doc """
  Checks if a token is revoked by looking up its JTI in Redis.
  Returns {:ok, false} if not revoked, {:ok, true} if revoked.
  """
  def revoked?(token) do
    with {:ok, %{"jti" => jti}} <- extract_jti(token),
         {:ok, redis_url} <- get_redis_url(),
         {:ok, conn} <- Redix.start_link(redis_url) do
      result =
        case Redix.command(conn, ["GET", "revoked:#{jti}"]) do
          {:ok, nil} -> {:ok, false}
          {:ok, _} -> {:ok, true}
          {:error, _} -> {:ok, false}
        end

      Redix.stop(conn)
      result
    else
      _ -> {:ok, false}
    end
  end

  @doc """
  Checks if a token is revoked by JTI directly.
  Returns {:ok, false} if not revoked, {:ok, true} if revoked.
  """
  def jti_revoked?(jti) do
    with {:ok, redis_url} <- get_redis_url(),
         {:ok, conn} <- Redix.start_link(redis_url) do
      result =
        case Redix.command(conn, ["GET", "revoked:#{jti}"]) do
          {:ok, nil} -> {:ok, false}
          {:ok, _} -> {:ok, true}
          {:error, _} -> {:ok, false}
        end

      Redix.stop(conn)
      result
    else
      _ -> {:ok, false}
    end
  end

  @doc """
  Revokes all tokens for a specific user.
  """
  def revoke_user_tokens(user_id) do
    with {:ok, redis_url} <- get_redis_url(),
         {:ok, conn} <- Redix.start_link(redis_url) do
      # Store user revocation with 7 days TTL (max refresh token lifetime)
      ttl = 7 * 24 * 60 * 60

      result = Redix.command(conn, ["SETEX", "revoked_user:#{user_id}", ttl, "1"])
      Redix.stop(conn)
      result
    else
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Check if all tokens for a user have been revoked.
  """
  def user_tokens_revoked?(user_id) do
    with {:ok, redis_url} <- get_redis_url(),
         {:ok, conn} <- Redix.start_link(redis_url) do
      result =
        case Redix.command(conn, ["GET", "revoked_user:#{user_id}"]) do
          {:ok, nil} -> {:ok, false}
          {:ok, _} -> {:ok, true}
          {:error, _} -> {:ok, false}
        end

      Redix.stop(conn)
      result
    else
      _ -> {:ok, false}
    end
  end

  defp extract_jti(token) do
    case Guardian.decode_and_verify(JutsuWeb.Auth.Guardian, token) do
      {:ok, claims} -> {:ok, claims}
      {:error, reason} -> {:error, reason}
    end
  end

  defp get_redis_url do
    case Application.get_env(:jutsu, :rate_limit)[:redis_url] do
      nil -> {:error, :redis_not_configured}
      url -> {:ok, url}
    end
  end
end
