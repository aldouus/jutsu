defmodule JutsuWeb.Plugs.Authorize do
  import Plug.Conn
  import Phoenix.Controller, only: [json: 2]

  def init(opts), do: opts

  # opts: %{action: atom(), policy: module(), load: :repo | :user | {:repo, :by_param}}
  def call(conn, opts) do
    actor = Guardian.Plug.current_resource(conn)
    action = Keyword.fetch!(opts, :action)
    policy = Keyword.fetch!(opts, :policy)

    with {:ok, target} <- load_target(conn, Keyword.get(opts, :load)),
         :ok <- Bodyguard.permit(policy, action, actor, target) do
      assign(conn, :auth_target, target)
    else
      {:error, :not_found} ->
        conn |> Plug.Conn.put_status(:not_found) |> json(%{error: "not_found"}) |> halt()

      {:error, :unauthorized} when not is_nil(actor) ->
        conn
        |> Plug.Conn.put_status(:forbidden)
        |> json(%{error: "forbidden"})
        |> halt()

      {:error, _} ->
        conn
        |> Plug.Conn.put_status(:not_found)
        |> json(%{error: "not_found"})
        |> halt()
    end
  end

  defp load_target(_conn, nil), do: {:ok, nil}
  defp load_target(conn, :user_by_id_param), do: {:ok, conn.params["id"]}
  defp load_target(conn, :user_by_user_id_param), do: {:ok, conn.params["user_id"]}

  defp load_target(conn, :user_by_username_param) do
    case conn.params["username"] do
      nil -> {:error, :not_found}
      username ->
        case Jutsu.Accounts.get_user_by_username(username) do
          nil -> {:error, :not_found}
          user -> {:ok, user.id}
        end
    end
  end

  defp load_target(conn, :repo_by_id_param) do
    case conn.params["id"] do
      nil -> {:error, :not_found}
      repo_id -> {:ok, Jutsu.Repos.get_repository!(repo_id)}
    end
  rescue
    Ecto.NoResultsError -> {:error, :not_found}
  end

  defp load_target(conn, {:repo_from_query_param, key}) do
    case conn.params[key] do
      nil -> {:error, :not_found}
      repo_id -> {:ok, Jutsu.Repos.get_repository!(repo_id)}
    end
  rescue
    Ecto.NoResultsError -> {:error, :not_found}
  end

  @doc """
  Authorizes access to a repository and assigns it to conn.assigns[:authorized_repo].
  This allows callers to reuse the loaded repository without additional DB queries.
  """
  def authorize_repo(conn, action, repo_id) do
    actor = Guardian.Plug.current_resource(conn)

    with repo when not is_nil(repo) <- Jutsu.Repos.get_repository!(repo_id),
         :ok <- Bodyguard.permit(JutsuWeb.Policies.RepoPolicy, action, actor, repo) do
      assign(conn, :authorized_repo, repo)
    else
      {:error, :unauthorized} when not is_nil(actor) ->
        conn
        |> Plug.Conn.put_status(:forbidden)
        |> json(%{error: "forbidden"})
        |> halt()

      _ ->
        conn
        |> Plug.Conn.put_status(:not_found)
        |> json(%{error: "not_found"})
        |> halt()
    end
  rescue
    Ecto.NoResultsError ->
      conn |> Plug.Conn.put_status(:not_found) |> json(%{error: "not_found"}) |> halt()
  end
end
