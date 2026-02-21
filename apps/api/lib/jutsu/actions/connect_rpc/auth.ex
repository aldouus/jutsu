defmodule Jutsu.Actions.ConnectRPC.Auth do
  @moduledoc false

  import Plug.Conn

  def authenticate_runner(conn) do
    uuid = get_req_header(conn, "x-runner-uuid") |> List.first()
    token = get_req_header(conn, "x-runner-token") |> List.first()

    cond do
      is_nil(uuid) or is_nil(token) ->
        {:error, :missing_credentials}

      true ->
        Jutsu.Actions.Runners.verify_runner(uuid, token)
    end
  end
end
