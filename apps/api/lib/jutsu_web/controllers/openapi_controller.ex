defmodule JutsuWeb.OpenApiController do
  use JutsuWeb, :controller

  action_fallback JutsuWeb.FallbackController

  def show(conn, _params) do
    # Return 404 for any failure to hide endpoint existence
    with {:ok, token} <- extract_token(conn),
         {:ok, user, _claims} <- JutsuWeb.Auth.Guardian.resource_from_token(token),
         true <- Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
      case conn.private[:oaskit_spec] do
        nil ->
          conn
          |> put_status(:not_found)
          |> json(%{error: "not_found"})

        spec ->
          json(conn, spec)
      end
    else
      _ ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "not_found"})
    end
  end

  defp extract_token(conn) do
    case Plug.Conn.get_req_header(conn, "authorization") do
      ["Bearer " <> token] -> {:ok, token}
      _ -> {:error, :no_token}
    end
  end
end
