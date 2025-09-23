defmodule JutsuWeb.Plugs.RequireAdmin do
  def init(opts), do: opts

  def call(conn, _opts) do
    JutsuWeb.Plugs.Authorize.call(conn,
      action: :admin_only,
      policy: JutsuWeb.Policies.UserPolicy
    )
  end
end
