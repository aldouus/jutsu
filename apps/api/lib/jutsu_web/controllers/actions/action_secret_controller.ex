defmodule JutsuWeb.ActionSecretController do
  use JutsuWeb, :controller

  alias Jutsu.Actions

  action_fallback JutsuWeb.FallbackController

  def index(conn, params) do
    owner_type = Map.get(params, "owner_type", "repository")
    owner_id = Map.get(params, "owner_id")

    conn = authorize_admin(conn, owner_type, owner_id)
    if conn.halted, do: conn

    secrets = Actions.list_secrets(owner_type, owner_id)
    json(conn, %{data: secrets})
  end

  def create(conn, params) do
    owner_type = Map.get(params, "owner_type", "repository")
    owner_id = Map.get(params, "owner_id")

    conn = authorize_admin(conn, owner_type, owner_id)
    if conn.halted, do: conn

    current_user = conn.assigns[:current_user]

    case Actions.create_secret(%{
           name: params["name"],
           value: params["value"],
           owner_type: owner_type,
           owner_id: owner_id,
           created_by_id: current_user.id
         }) do
      {:ok, secret} ->
        conn |> put_status(:created) |> json(%{data: %{id: secret.id, name: secret.name}})

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  def delete(conn, %{"name" => name} = params) do
    owner_type = Map.get(params, "owner_type", "repository")
    owner_id = Map.get(params, "owner_id")

    conn = authorize_admin(conn, owner_type, owner_id)
    if conn.halted, do: conn

    case Actions.delete_secret(owner_type, owner_id, name) do
      {:ok, _} -> json(conn, %{message: "secret deleted"})
      {:error, :not_found} -> {:error, :not_found}
    end
  end

  defp authorize_admin(conn, "repository", repo_id) when is_binary(repo_id) do
    repo = Jutsu.Repo.get(Jutsu.Repos.Repository, repo_id)
    current_user = conn.assigns[:current_user]

    case Bodyguard.permit(JutsuWeb.Policies.ActionsPolicy, :actions_admin, current_user, repo) do
      :ok -> conn
      {:error, _} -> conn |> put_status(:forbidden) |> json(%{error: "forbidden"}) |> halt()
    end
  end

  defp authorize_admin(conn, _owner_type, _owner_id) do
    current_user = conn.assigns[:current_user]

    if Jutsu.RBAC.user_has_role?(current_user.id, "admin", "system", nil) do
      conn
    else
      conn |> put_status(:forbidden) |> json(%{error: "forbidden"}) |> halt()
    end
  end
end
