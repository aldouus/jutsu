defmodule JutsuWeb.ErrorController do
  @moduledoc """
  Controller for handling HTTP errors like 404 Not Found.
  """
  use JutsuWeb, :controller

  operation :not_found, false

  def not_found(conn, _params) do
    conn
    |> put_status(:not_found)
    |> put_view(json: JutsuWeb.ErrorJSON)
    |> render(:"404")
  end
end
