defmodule JutsuWeb.ActionSecretController do
  use JutsuWeb, :controller

  alias Jutsu.Actions

  action_fallback JutsuWeb.FallbackController

  tags ["actions"]

  operation :index,
    operation_id: "list_action_secrets",
    summary: "List action secrets",
    security: [%{"bearer" => []}],
    parameters: [
      owner_type: [in: :query, schema: %{type: :string}],
      owner_id: [in: :query, schema: %{type: :string, nullable: true}]
    ],
    responses: [
      ok: [description: "List of secrets", content: %{"application/json" => [schema: %{type: :object, properties: %{data: %{type: :array, items: %{type: :object}}}}]}]
    ]

  def index(conn, params) do
    owner_type = Map.get(params, "owner_type", "repository")
    owner_id = Map.get(params, "owner_id")

    conn = authorize_admin(conn, owner_type, owner_id)
    if conn.halted, do: conn

    secrets = Actions.list_secrets(owner_type, owner_id)
    json(conn, %{data: secrets})
  end

  operation :create,
    operation_id: "create_action_secret",
    summary: "Create an action secret",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              value: %{type: :string},
              owner_type: %{type: :string},
              owner_id: %{type: :string, nullable: true}
            },
            required: [:name, :value]
          }
        ]
      }
    ],
    responses: [
      created: [description: "Secret created", content: %{"application/json" => [schema: %{type: :object}]}]
    ]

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

  operation :delete,
    operation_id: "delete_action_secret",
    summary: "Delete an action secret",
    security: [%{"bearer" => []}],
    parameters: [
      name: [in: :path, schema: %{type: :string}, required: true],
      owner_type: [in: :query, schema: %{type: :string}],
      owner_id: [in: :query, schema: %{type: :string, nullable: true}]
    ],
    responses: [
      ok: [description: "Secret deleted", content: %{"application/json" => [schema: %{type: :object, properties: %{message: %{type: :string}}}]}],
      not_found: [description: "Not found"]
    ]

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
