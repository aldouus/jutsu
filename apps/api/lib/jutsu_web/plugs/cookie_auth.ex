defmodule JutsuWeb.Plugs.CookieAuth do
  @moduledoc """
  Reads the `jutsu-access-token` cookie and sets the Authorization header
  when no Bearer token is already present. This allows browser requests
  to authenticate directly with the API without a proxy layer.
  """

  import Plug.Conn

  def init(opts), do: opts

  def call(conn, _opts) do
    if get_req_header(conn, "authorization") == [] do
      case conn.cookies["jutsu-access-token"] do
        nil -> conn
        "" -> conn
        token -> put_req_header(conn, "authorization", "Bearer #{token}")
      end
    else
      conn
    end
  end
end
