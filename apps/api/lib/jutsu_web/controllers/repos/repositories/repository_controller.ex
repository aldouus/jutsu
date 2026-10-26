defmodule JutsuWeb.RepositoryController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Repos.Repositories.RepositorySchema
  alias Jutsu.Repos
  alias Jutsu.Repos.Repository

  action_fallback JutsuWeb.FallbackController

  tags ["repositories"]

  operation :index,
    operation_id: "list_repositories",
    summary: "List repositories",
    parameters: [
      limit: [
        in: :query,
        description: "Maximum number of repositories to return (1-100, default 50)",
        schema: %{type: :integer, minimum: 1, maximum: 100, default: 50},
        required: false
      ],
      cursor: [
        in: :query,
        description: "Pagination cursor from previous response",
        schema: %{type: :string},
        required: false
      ]
    ],
    responses: [
      ok: [
        description: "Paginated list of repositories",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: %{type: :array, items: RepositorySchema.json_schema()},
                next_cursor: %{
                  type: :string,
                  nullable: true,
                  description: "Cursor for next page, null if no more results"
                }
              },
              required: [:data]
            }
          ]
        }
      ],
      too_many_requests: [
        description: "Rate limit exceeded",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                error: %{type: :string},
                retry_after: %{type: :integer, description: "Seconds until rate limit resets"}
              }
            }
          ]
        }
      ]
    ]

  def index(conn, params) do
    current_user = conn.assigns[:current_user]

    %{entries: repositories, next_cursor: next} =
      if current_user do
        Repos.list_repositories_visible_to_user(current_user, params)
      else
        Repos.list_public_repositories_paginated(params)
      end

    render(conn, :index,
      repositories: repositories,
      next_cursor: next,
      current_user: current_user
    )
  end

  operation :create,
    operation_id: "create_repository",
    summary: "Create repository",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              description: %{type: :string},
              url: %{type: :string},
              visibility: %{type: :string, enum: ["public", "private"]},
              owner_user_id: %{type: :string, format: :uuid},
              owner_team_id: %{type: :string, format: :uuid}
            },
            required: [:name, :visibility]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: RepositorySchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    current_user = conn.assigns[:current_user]
    base_params = Map.get(params, "repository", params)

    name = Map.get(base_params, "name") || Map.get(base_params, :name)
    url_param = Map.get(base_params, "url") || Map.get(base_params, :url)

    with {:ok, {owner_slug, owner_fields}} <- create_owner(current_user, base_params) do
      built_url =
        if is_binary(owner_slug) and is_binary(name) do
          owner_slug <> "/" <> name
        end

      repository_params =
        base_params
        |> Map.drop(["url", :url, "owner_user_id", :owner_user_id])
        |> Map.merge(owner_fields)
        |> maybe_put("url", built_url)

      with :ok <- reject_client_url(url_param, built_url),
           {:ok, %Repository{} = repository} <- Repos.create_repository(repository_params) do
        conn
        |> put_status(:created)
        |> put_resp_header("location", ~p"/api/repositories/#{repository}")
        |> render(:show, repository: repository, current_user: current_user)
      end
    end
  end

  operation :show,
    operation_id: "get_repository",
    summary: "Get repository",
    parameters: [
      id: [in: :path, description: "Repository ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Repository",
        content: %{"application/json" => [schema: RepositorySchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => _id}) do
    conn
    |> JutsuWeb.Plugs.Authorize.call(
      action: :read_repository,
      policy: JutsuWeb.Policies.RepoPolicy,
      load: :repo_by_id_param
    )
    |> JutsuWeb.Plugs.Authorize.unless_halted(fn conn ->
      current_user = conn.assigns[:current_user]
      render(conn, :show, repository: conn.assigns[:auth_target], current_user: current_user)
    end)
  end

  operation :show_by_url,
    operation_id: "get_repository_by_url",
    summary: "Get public repository by owner and name",
    parameters: [
      owner: [
        in: :path,
        description: "Repository owner username",
        schema: %{type: :string},
        required: true
      ],
      name: [in: :path, description: "Repository name", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Public repository",
        content: %{"application/json" => [schema: RepositorySchema.json_schema()]}
      ],
      not_found: [
        description: "Repository not found"
      ]
    ]

  def show_by_url(conn, %{"owner" => owner, "name" => name}) do
    url = "#{owner}/#{name}"
    current_user = conn.assigns[:current_user]

    case Repos.get_repository_by_url(url) do
      nil ->
        {:error, :not_found}

      repository ->
        case Bodyguard.permit(
               JutsuWeb.Policies.RepoPolicy,
               :read_repository,
               current_user,
               repository
             ) do
          :ok ->
            render(conn, :show, repository: repository, current_user: current_user)

          {:error, :unauthorized} when not is_nil(current_user) ->
            conn
            |> put_status(:forbidden)
            |> json(%{error: "forbidden"})

          {:error, _} ->
            {:error, :not_found}
        end
    end
  end

  defp maybe_put(map, _key, nil), do: map
  defp maybe_put(map, _key, value) when value in ["", :""], do: map
  defp maybe_put(map, key, value), do: Map.put(map, key, value)

  defp create_owner(current_user, params) do
    team_id = Map.get(params, "owner_team_id") || Map.get(params, :owner_team_id)

    if is_binary(team_id) and team_id != "" do
      authorize_team_owner(current_user, team_id)
    else
      caller_owner(current_user)
    end
  end

  defp authorize_team_owner(current_user, team_id) do
    case Jutsu.Repo.get(Jutsu.Accounts.Team, team_id) do
      %{id: id, slug: slug} when is_binary(slug) and slug != "" ->
        if team_owner_allowed?(current_user, id) do
          {:ok, {slug, %{"owner_team_id" => id}}}
        else
          {:error, :forbidden}
        end

      _ ->
        {:error, :forbidden}
    end
  end

  defp team_owner_allowed?(user, team_id) do
    Jutsu.Repos.RepoAccess.is_admin?(user) or team_member?(user && user.id, team_id)
  end

  defp team_member?(user_id, team_id) when is_binary(user_id) and is_binary(team_id) do
    not is_nil(Jutsu.Repo.get_by(Jutsu.Accounts.TeamMember, user_id: user_id, team_id: team_id))
  end

  defp team_member?(_, _), do: false

  defp caller_owner(%{id: id, username: username}) when is_binary(username) do
    {:ok, {username, %{"owner_user_id" => id, "owner_team_id" => nil}}}
  end

  defp caller_owner(_) do
    {:ok, {nil, %{}}}
  end

  defp reject_client_url(url_param, built_url) do
    cond do
      not is_binary(url_param) ->
        :ok

      url_param == built_url ->
        :ok

      true ->
        {:error,
         %Repository{}
         |> Ecto.Changeset.change(%{})
         |> Ecto.Changeset.add_error(:url, "must match the server-built owner/name")}
    end
  end

  defp stored_owner_slug(%{url: url}) when is_binary(url) do
    case String.split(url, "/", parts: 2) do
      [owner, _] -> owner
      _ -> nil
    end
  end

  defp stored_owner_slug(_), do: nil

  defp owner_prefix(url) when is_binary(url) do
    case String.split(url, "/", parts: 2) do
      [owner, _] -> owner
      _ -> url
    end
  end

  defp owner_prefix(_), do: nil

  operation :update,
    operation_id: "update_repository",
    summary: "Update repository",
    parameters: [
      id: [in: :path, description: "Repository ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              description: %{type: :string},
              url: %{type: :string},
              visibility: %{type: :string, enum: ["public", "private"]},
              owner_user_id: %{type: :string, format: :uuid},
              owner_team_id: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Repository",
        content: %{"application/json" => [schema: RepositorySchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => _id} = params) do
    conn
    |> JutsuWeb.Plugs.Authorize.call(
      action: :update_repository,
      policy: JutsuWeb.Policies.RepoPolicy,
      load: :repo_by_id_param
    )
    |> JutsuWeb.Plugs.Authorize.unless_halted(fn conn ->
      raw = params |> Map.get("repository", params) |> Map.delete("id")
      repository = conn.assigns[:auth_target]
      current_user = conn.assigns[:current_user]
      name = Map.get(raw, "name") || Map.get(raw, :name)
      client_url = Map.get(raw, "url") || Map.get(raw, :url)
      owner_slug = stored_owner_slug(repository)

      cond do
        is_binary(client_url) and owner_prefix(client_url) != owner_slug ->
          {:error,
           repository
           |> Ecto.Changeset.change(%{})
           |> Ecto.Changeset.add_error(:url, "cannot change owner prefix")}

        true ->
          repository_params =
            raw
            |> Map.drop([
              "url",
              :url,
              "owner_user_id",
              :owner_user_id,
              "owner_team_id",
              :owner_team_id
            ])
            |> then(fn params ->
              if is_binary(name) and is_binary(owner_slug) do
                Map.put(params, "url", owner_slug <> "/" <> name)
              else
                params
              end
            end)

          with {:ok, %Repository{} = updated} <-
                 Repos.update_repository(repository, repository_params) do
            render(conn, :show, repository: updated, current_user: current_user)
          end
      end
    end)
  end

  operation :delete,
    operation_id: "delete_repository",
    summary: "Delete repository",
    parameters: [
      id: [in: :path, description: "Repository ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      accepted: [description: "Accepted — deletion is processing in the background"]
    ]

  def delete(conn, %{"id" => _id}) do
    conn
    |> JutsuWeb.Plugs.Authorize.call(
      action: :delete_repository,
      policy: JutsuWeb.Policies.RepoPolicy,
      load: :repo_by_id_param
    )
    |> JutsuWeb.Plugs.Authorize.unless_halted(fn conn ->
      with {:ok, %Repository{}} <- Repos.delete_repository(conn.assigns[:auth_target]) do
        send_resp(conn, :accepted, "")
      end
    end)
  end
end
