defmodule JutsuWeb.AuthErrorHandler do
  import Plug.Conn
  import Phoenix.Controller, only: [json: 2]

  def auth_error(conn, {_type, reason}, _opts) do
    conn
    |> put_status(:unauthorized)
    |> json(%{error: "unauthorized", reason: to_string(reason)})
  end
end
