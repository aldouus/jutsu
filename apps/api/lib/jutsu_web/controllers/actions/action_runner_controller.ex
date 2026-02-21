defmodule JutsuWeb.ActionRunnerController do
  use JutsuWeb, :controller

  alias Jutsu.Actions

  action_fallback JutsuWeb.FallbackController

  def index(conn, params) do
    current_user = conn.assigns[:current_user]

    unless Jutsu.RBAC.user_has_role?(current_user.id, "admin", "system", nil) or
             has_actions_admin?(current_user, params) do
      conn |> put_status(:forbidden) |> json(%{error: "forbidden"}) |> halt()
    end

    %{entries: runners, next_cursor: next} = Actions.list_runners(params)

    json(conn, %{
      data:
        Enum.map(runners, fn r ->
          %{
            id: r.id,
            uuid: r.uuid,
            name: r.name,
            labels: r.labels,
            version: r.version,
            status: r.status,
            last_online_at: r.last_online_at,
            ephemeral: r.ephemeral,
            owner_type: r.owner_type,
            owner_id: r.owner_id,
            inserted_at: r.inserted_at
          }
        end),
      next_cursor: next
    })
  end

  def create_registration_token(conn, params) do
    current_user = conn.assigns[:current_user]
    owner_type = Map.get(params, "owner_type", "repository")
    owner_id = Map.get(params, "owner_id")

    if owner_type == "repository" and owner_id do
      conn = authorize_actions_admin(conn, owner_id)
      if conn.halted, do: conn
    else
      unless Jutsu.RBAC.user_has_role?(current_user.id, "admin", "system", nil) do
        conn |> put_status(:forbidden) |> json(%{error: "forbidden"}) |> halt()
      end
    end

    case Actions.create_registration_token(%{
           owner_type: owner_type,
           owner_id: owner_id,
           created_by_id: current_user.id
         }) do
      {:ok, _record, raw_token} ->
        json(conn, %{token: raw_token})

      {:error, changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: "failed to create token", details: inspect(changeset.errors)})
    end
  end

  def delete(conn, %{"id" => id}) do
    case Actions.get_runner(id) do
      nil ->
        {:error, :not_found}

      runner ->
        current_user = conn.assigns[:current_user]

        if runner.owner_type == "repository" do
          conn = authorize_actions_admin(conn, runner.owner_id)
          if conn.halted, do: conn
        else
          unless Jutsu.RBAC.user_has_role?(current_user.id, "admin", "system", nil) do
            conn |> put_status(:forbidden) |> json(%{error: "forbidden"}) |> halt()
          end
        end

        Actions.delete_runner(runner)
        json(conn, %{message: "runner deleted"})
    end
  end

  defp authorize_actions_admin(conn, repo_id) do
    repo = Jutsu.Repo.get(Jutsu.Repos.Repository, repo_id)
    current_user = conn.assigns[:current_user]

    case Bodyguard.permit(JutsuWeb.Policies.ActionsPolicy, :actions_admin, current_user, repo) do
      :ok -> conn
      {:error, _} -> conn |> put_status(:forbidden) |> json(%{error: "forbidden"}) |> halt()
    end
  end

  defp has_actions_admin?(user, params) do
    case Map.get(params, "owner_id") do
      nil -> false
      owner_id -> Jutsu.RBAC.user_has_permission?(user.id, "actions:admin", "repo", owner_id)
    end
  end
end
