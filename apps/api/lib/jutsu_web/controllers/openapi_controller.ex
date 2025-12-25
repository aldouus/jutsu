defmodule JutsuWeb.OpenApiController do
  use JutsuWeb, :controller

  action_fallback JutsuWeb.FallbackController

  def show(conn, _params) do
    actor = Guardian.Plug.current_resource(conn)

    # Return 404 for security reasons to hide endpoint existence from non-admins
    case Jutsu.RBAC.user_has_role?(actor.id, "admin", "system", nil) do
      true ->
        case conn.private[:oaskit_spec] do
          nil ->
            conn
            |> put_status(:not_found)
            |> json(%{error: "not_found"})

          spec ->
            json(conn, spec)
        end

      false ->
        conn
        |> put_status(:not_found)
        |> json(%{error: "not_found"})
    end
  end
end
