defmodule Jutsu.Redis do
  @moduledoc """
  Supervised Redis connection for token revocation, WebAuthn challenges, and other services.
  Uses a single persistent connection instead of opening/closing per request.
  """

  def child_spec(_opts) do
    redis_url = Application.get_env(:jutsu, :rate_limit)[:redis_url] || "redis://localhost:6379"

    %{
      id: __MODULE__,
      start: {Redix, :start_link, [redis_url, [name: __MODULE__, socket_opts: [:inet6]]]}
    }
  end

  def command(args) do
    case Redix.command(__MODULE__, args) do
      {:error, %Redix.ConnectionError{}} ->
        Process.sleep(100)
        Redix.command(__MODULE__, args)

      result ->
        result
    end
  end

  def command!(args) do
    Redix.command!(__MODULE__, args)
  end
end
