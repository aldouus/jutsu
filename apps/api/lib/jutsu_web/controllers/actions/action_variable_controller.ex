defmodule JutsuWeb.ActionVariableController do
  use JutsuWeb, :controller

  alias Jutsu.Actions

  action_fallback JutsuWeb.FallbackController

  tags ["actions"]

  operation :index,
    operation_id: "list_action_variables",
    summary: "List action variables",
    security: [%{"bearer" => []}],
    parameters: [
      owner_type: [in: :query, schema: %{type: :string}],
      owner_id: [in: :query, schema: %{type: :string, nullable: true}]
    ],
    responses: [
      ok: [description: "List of variables", content: %{"application/json" => [schema: %{type: :object, properties: %{data: %{type: :array, items: %{type: :object}}}}]}]
    ]

  def index(conn, params) do
    owner_type = Map.get(params, "owner_type", "repository")
    owner_id = Map.get(params, "owner_id")

    conn = authorize_admin(conn, owner_type, owner_id)
    if conn.halted, do: conn

    variables = Actions.list_variables(owner_type, owner_id)

    json(conn, %{
      data:
        Enum.map(variables, fn v ->
          %{id: v.id, name: v.name, value: v.value, inserted_at: v.inserted_at, updated_at: v.updated_at}
        end)
    })
  end

  operation :create,
    operation_id: "create_action_variable",
    summary: "Create an action variable",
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
      created: [description: "Variable created", content: %{"application/json" => [schema: %{type: :object}]}]
    ]

  def create(conn, params) do
    owner_type = Map.get(params, "owner_type", "repository")
    owner_id = Map.get(params, "owner_id")

    conn = authorize_admin(conn, owner_type, owner_id)
    if conn.halted, do: conn

    case Actions.create_variable(%{
           name: params["name"],
           value: params["value"],
           owner_type: owner_type,
           owner_id: owner_id
         }) do
      {:ok, variable} ->
        conn
        |> put_status(:created)
        |> json(%{data: %{id: variable.id, name: variable.name, value: variable.value}})

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  operation :update,
    operation_id: "update_action_variable",
    summary: "Update an action variable",
    security: [%{"bearer" => []}],
    parameters: [
      name: [in: :path, schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              value: %{type: :string},
              owner_type: %{type: :string},
              owner_id: %{type: :string, nullable: true}
            },
            required: [:value]
          }
        ]
      }
    ],
    responses: [
      ok: [description: "Variable updated", content: %{"application/json" => [schema: %{type: :object}]}],
      not_found: [description: "Not found"]
    ]

  def update(conn, %{"name" => name} = params) do
    owner_type = Map.get(params, "owner_type", "repository")
    owner_id = Map.get(params, "owner_id")

    conn = authorize_admin(conn, owner_type, owner_id)
    if conn.halted, do: conn

    case Actions.get_variable(owner_type, owner_id, name) do
      nil ->
        {:error, :not_found}

      variable ->
        case Actions.update_variable(variable, %{value: params["value"]}) do
          {:ok, updated} ->
            json(conn, %{data: %{id: updated.id, name: updated.name, value: updated.value}})

          {:error, changeset} ->
            {:error, changeset}
        end
    end
  end

  operation :delete,
    operation_id: "delete_action_variable",
    summary: "Delete an action variable",
    security: [%{"bearer" => []}],
    parameters: [
      name: [in: :path, schema: %{type: :string}, required: true],
      owner_type: [in: :query, schema: %{type: :string}],
      owner_id: [in: :query, schema: %{type: :string, nullable: true}]
    ],
    responses: [
      ok: [description: "Variable deleted", content: %{"application/json" => [schema: %{type: :object, properties: %{message: %{type: :string}}}]}],
      not_found: [description: "Not found"]
    ]

  def delete(conn, %{"name" => name} = params) do
    owner_type = Map.get(params, "owner_type", "repository")
    owner_id = Map.get(params, "owner_id")

    conn = authorize_admin(conn, owner_type, owner_id)
    if conn.halted, do: conn

    case Actions.delete_variable(owner_type, owner_id, name) do
      {:ok, _} -> json(conn, %{message: "variable deleted"})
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
