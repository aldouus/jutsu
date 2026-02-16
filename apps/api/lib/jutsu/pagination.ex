defmodule Jutsu.Pagination do
  @moduledoc false

  def encode_cursor(map) when is_map(map) do
    map
    |> Jason.encode!()
    |> Base.url_encode64(padding: false)
  end

  def decode_cursor(nil), do: nil
  def decode_cursor(""), do: nil

  def decode_cursor(cursor) when is_binary(cursor) do
    with {:ok, bin} <- Base.url_decode64(cursor, padding: false),
         {:ok, map} <- Jason.decode(bin) do
      map
    else
      _ -> nil
    end
  end

  def cap_limit(limit, max_limit \\ 100, default \\ 50) do
    limit
    |> case do
      nil -> default
      v when is_binary(v) -> String.to_integer(v)
      v when is_integer(v) -> v
      _ -> default
    end
    |> max(1)
    |> min(max_limit)
  end
end
