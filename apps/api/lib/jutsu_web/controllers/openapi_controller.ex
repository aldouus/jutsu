defmodule JutsuWeb.OpenApiController do
  use JutsuWeb, :controller

  def show(conn, _params) do
    conn =
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :admin_only,
        policy: JutsuWeb.Policies.UserPolicy
      )

    case conn.private[:oaskit_spec] do
      nil -> conn |> put_status(:not_found) |> json(%{error: "not_found"})
      spec -> json(conn, spec)
    end
  end
end
