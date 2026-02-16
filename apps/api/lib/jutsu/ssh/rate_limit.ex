defmodule Jutsu.SSH.RateLimit do
  @moduledoc """
  Rate limiting for SSH operations using the existing Hammer-based rate limiter.
  """

  alias Jutsu.RateLimit

  @auth_limit 10
  @auth_window_ms :timer.minutes(5)

  @fetch_limit 300
  @push_limit 100
  @operation_window_ms :timer.minutes(1)

  @doc """
  Check rate limit for SSH authentication attempts by IP.
  """
  def check_auth(peer_ip) do
    key = auth_key(peer_ip)

    case RateLimit.hit(key, @auth_window_ms, @auth_limit) do
      {:allow, _count} -> :ok
      {:deny, _limit} -> {:error, :rate_limited}
    end
  end

  def reset_auth(peer_ip) do
    RateLimit.set(auth_key(peer_ip), @auth_window_ms, 0)
  end

  defp auth_key(peer_ip), do: "ssh:auth:#{peer_ip}"

  @doc """
  Check rate limit for Git operations by user ID.
  """
  def check_operation(user_id, :fetch) do
    key = "ssh:fetch:#{user_id}"

    case RateLimit.hit(key, @operation_window_ms, @fetch_limit) do
      {:allow, _count} -> :ok
      {:deny, _limit} -> {:error, :rate_limited}
    end
  end

  def check_operation(user_id, :push) do
    key = "ssh:push:#{user_id}"

    case RateLimit.hit(key, @operation_window_ms, @push_limit) do
      {:allow, _count} -> :ok
      {:deny, _limit} -> {:error, :rate_limited}
    end
  end
end
