defmodule JutsuWeb.Plugs.Authorize do
  import Plug.Conn
  import Phoenix.Controller, only: [json: 2]

  def init(opts), do: opts

  def call(conn, opts) do
    actor = current_actor(conn)
    action = Keyword.fetch!(opts, :action)
    policy = Keyword.fetch!(opts, :policy)

    with {:ok, target} <- load_target(conn, Keyword.get(opts, :load)),
         :ok <- Bodyguard.permit(policy, action, actor, target) do
      assign(conn, :auth_target, target)
    else
      {:error, :not_found} ->
        halt_not_found(conn)

      {:error, :bad_request} ->
        halt_bad_request(conn, "repository_id is invalid")

      {:error, :unauthorized} when not is_nil(actor) ->
        halt_forbidden(conn)

      {:error, _} ->
        halt_not_found(conn)
    end
  end

  defp load_target(_conn, nil), do: {:ok, nil}
  defp load_target(conn, :user_by_id_param), do: {:ok, conn.params["id"]}
  defp load_target(conn, :user_by_user_id_param), do: {:ok, conn.params["user_id"]}

  defp load_target(conn, :user_by_username_param) do
    case conn.params["username"] do
      nil ->
        {:error, :not_found}

      username ->
        case Jutsu.Accounts.get_user_by_username(username) do
          nil -> {:error, :not_found}
          user -> {:ok, user.id}
        end
    end
  end

  defp load_target(conn, :repo_by_id_param) do
    load_repository(conn.params["id"])
  end

  defp load_target(conn, {:repo_from_query_param, key}) do
    load_repository(conn.params[key])
  end

  defp load_repository(nil), do: {:error, :not_found}

  defp load_repository(repo_id) do
    case Ecto.UUID.cast(repo_id) do
      :error ->
        {:error, :bad_request}

      {:ok, _} ->
        {:ok, Jutsu.Repos.get_repository!(repo_id)}
    end
  rescue
    Ecto.NoResultsError -> {:error, :not_found}
  end

  def authorize_repo(conn, action, repo_id) do
    cond do
      conn.halted ->
        {:halt, conn}

      not is_binary(repo_id) or repo_id == "" ->
        {:halt, halt_bad_request(conn, "repository_id is required")}

      match?(:error, Ecto.UUID.cast(repo_id)) ->
        {:halt, halt_bad_request(conn, "repository_id is invalid")}

      true ->
        actor = current_actor(conn)

        with repo when not is_nil(repo) <- Jutsu.Repos.get_repository!(repo_id),
             :ok <- Bodyguard.permit(JutsuWeb.Policies.RepoPolicy, action, actor, repo) do
          {:ok, assign(conn, :authorized_repo, repo)}
        else
          {:error, :unauthorized} when not is_nil(actor) ->
            {:halt, halt_forbidden(conn)}

          _ ->
            {:halt, halt_not_found(conn)}
        end
    end
  rescue
    Ecto.NoResultsError ->
      {:halt, halt_not_found(conn)}
  end

  def authorize_repo_from(conn, action, source) do
    case resolve_repo_id(source) do
      {:ok, repo_id} -> authorize_repo(conn, action, repo_id)
      {:error, :not_found} -> {:halt, halt_not_found(conn)}
    end
  end

  def with_repo(conn, action, repo_id, fun) when is_function(fun, 2) do
    case authorize_repo(conn, action, repo_id) do
      {:ok, conn} -> fun.(conn, conn.assigns.authorized_repo)
      {:halt, conn} -> conn
    end
  end

  def with_repo_from(conn, action, source, fun) when is_function(fun, 2) do
    case authorize_repo_from(conn, action, source) do
      {:ok, conn} -> fun.(conn, conn.assigns.authorized_repo)
      {:halt, conn} -> conn
    end
  end

  def permit(conn, policy, action, target) do
    actor = current_actor(conn)

    case Bodyguard.permit(policy, action, actor, target) do
      :ok ->
        {:ok, conn}

      {:error, :unauthorized} when not is_nil(actor) ->
        {:halt, halt_forbidden(conn)}

      _ ->
        {:halt, halt_not_found(conn)}
    end
  end

  def with_permit(conn, policy, action, target, fun) when is_function(fun, 1) do
    case permit(conn, policy, action, target) do
      {:ok, conn} -> fun.(conn)
      {:halt, conn} -> conn
    end
  end

  def unless_halted(%Plug.Conn{halted: true} = conn, _fun), do: conn
  def unless_halted(conn, fun) when is_function(fun, 1), do: fun.(conn)

  def with_actions_admin(conn, "repository", repo_id, fun) when is_binary(repo_id) do
    case Ecto.UUID.cast(repo_id) do
      :error ->
        halt_bad_request(conn, "repository_id is invalid")

      {:ok, _} ->
        case Jutsu.Repo.get(Jutsu.Repos.Repository, repo_id) do
          nil -> halt_not_found(conn)
          repo -> with_permit(conn, JutsuWeb.Policies.ActionsPolicy, :actions_admin, repo, fun)
        end
    end
  end

  def with_actions_admin(conn, _owner_type, _owner_id, fun) do
    with_permit(conn, JutsuWeb.Policies.UserPolicy, :admin_only, nil, fun)
  end

  def with_actions_read(conn, repo_id, fun) do
    case Ecto.UUID.cast(repo_id) do
      :error ->
        halt_bad_request(conn, "repository_id is invalid")

      {:ok, _} ->
        case Jutsu.Repo.get(Jutsu.Repos.Repository, repo_id) do
          nil -> halt_not_found(conn)
          repo -> with_permit(conn, JutsuWeb.Policies.ActionsPolicy, :actions_read, repo, fun)
        end
    end
  end

  defp current_actor(conn) do
    Guardian.Plug.current_resource(conn) || conn.assigns[:current_user]
  end

  defp resolve_repo_id({:repository, repo_id}) when is_binary(repo_id), do: {:ok, repo_id}

  defp resolve_repo_id({:commit, id}) do
    commit = Jutsu.Repos.Commits.get_by_id_or_change_id!(id)
    {:ok, commit.repository_id}
  rescue
    Ecto.NoResultsError -> {:error, :not_found}
  end

  defp resolve_repo_id({:commit_file, id}) do
    commit_file = Jutsu.Repos.Commits.get_file!(id)
    commit = Jutsu.Repos.Commits.get!(commit_file.commit_id)
    {:ok, commit.repository_id}
  rescue
    Ecto.NoResultsError -> {:error, :not_found}
  end

  defp resolve_repo_id({:blob, id}) do
    case Jutsu.Repos.Blobs.repository_id_for_blob(id) do
      nil -> {:error, :not_found}
      repo_id -> {:ok, repo_id}
    end
  end

  defp resolve_repo_id({:bookmark, id}) do
    case Jutsu.Repo.get(Jutsu.Repos.Bookmark, id) do
      nil -> {:error, :not_found}
      bookmark -> {:ok, bookmark.repository_id}
    end
  end

  defp resolve_repo_id({:pull_request, id}) when is_binary(id) do
    pr = Jutsu.Repos.PullRequests.get!(id)
    {:ok, pr.repository_id}
  rescue
    Ecto.NoResultsError -> {:error, :not_found}
  end

  defp resolve_repo_id(_), do: {:error, :not_found}

  defp halt_forbidden(conn) do
    conn
    |> Plug.Conn.put_status(:forbidden)
    |> json(%{error: "forbidden"})
    |> halt()
  end

  defp halt_not_found(conn) do
    conn
    |> Plug.Conn.put_status(:not_found)
    |> json(%{error: "not_found"})
    |> halt()
  end

  defp halt_bad_request(conn, message) do
    conn
    |> Plug.Conn.put_status(:bad_request)
    |> json(%{error: message})
    |> halt()
  end
end
