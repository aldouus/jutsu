defmodule JutsuWeb.OpenApiController do
  use JutsuWeb, :controller

  def show(conn, _params) do
    conn =
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :admin_only,
        policy: JutsuWeb.Policies.UserPolicy
      )

    if conn.halted do
      conn
    else
      case conn.private[:oaskit] do
        %{spec: module} -> json(conn, module.spec())
        _ -> conn |> put_status(:not_found) |> json(%{error: "not_found"})
      end
    end
  end
end
