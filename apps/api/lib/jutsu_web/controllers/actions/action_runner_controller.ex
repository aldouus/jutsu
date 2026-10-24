defmodule JutsuWeb.ActionRunnerController do
  use JutsuWeb, :controller

  alias Jutsu.Actions

  action_fallback JutsuWeb.FallbackController

  tags ["actions"]

  operation :index,
    operation_id: "list_action_runners",
    summary: "List action runners",
    security: [%{"bearer" => []}],
    parameters: [
      owner_type: [in: :query, schema: %{type: :string}],
      owner_id: [in: :query, schema: %{type: :string}],
      cursor: [in: :query, schema: %{type: :string}],
      limit: [in: :query, schema: %{type: :integer}]
    ],
    responses: [
      ok: [
        description: "List of runners",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: %{type: :array, items: %{type: :object}},
                next_cursor: %{type: :string, nullable: true}
              }
            }
          ]
        }
      ]
    ]

  def index(conn, params) do
    current_user = conn.assigns[:current_user]

    conn =
      cond do
        Jutsu.RBAC.user_has_role?(current_user.id, "admin", "system", nil) ->
          conn

        has_actions_admin?(current_user, params) ->
          conn

        true ->
          case JutsuWeb.Plugs.Authorize.permit(
                 conn,
                 JutsuWeb.Policies.UserPolicy,
                 :admin_only,
                 nil
               ) do
            {:ok, conn} -> conn
            {:halt, conn} -> conn
          end
      end

    JutsuWeb.Plugs.Authorize.unless_halted(conn, fn conn ->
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
    end)
  end

  operation :create_registration_token,
    operation_id: "create_runner_registration_token",
    summary: "Create a runner registration token",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              owner_type: %{type: :string},
              owner_id: %{type: :string, nullable: true}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Registration token",
        content: %{
          "application/json" => [schema: %{type: :object, properties: %{token: %{type: :string}}}]
        }
      ]
    ]

  def create_registration_token(conn, _params) do
    JutsuWeb.Plugs.Authorize.with_permit(
      conn,
      JutsuWeb.Policies.UserPolicy,
      :admin_only,
      nil,
      fn conn ->
        current_user = conn.assigns[:current_user]

        case Actions.create_registration_token(%{
               owner_type: "user",
               owner_id: current_user.id,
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
    )
  end

  operation :delete,
    operation_id: "delete_action_runner",
    summary: "Delete an action runner",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Runner deleted",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{message: %{type: :string}}}
          ]
        }
      ],
      not_found: [description: "Not found"]
    ]

  def delete(conn, %{"id" => id}) do
    case Actions.get_runner(id) do
      nil ->
        {:error, :not_found}

      runner ->
        if runner.owner_type == "repository" do
          JutsuWeb.Plugs.Authorize.with_actions_admin(
            conn,
            "repository",
            runner.owner_id,
            fn conn ->
              Actions.delete_runner(runner)
              json(conn, %{message: "runner deleted"})
            end
          )
        else
          JutsuWeb.Plugs.Authorize.with_permit(
            conn,
            JutsuWeb.Policies.UserPolicy,
            :admin_only,
            nil,
            fn conn ->
              Actions.delete_runner(runner)
              json(conn, %{message: "runner deleted"})
            end
          )
        end
    end
  end

  defp has_actions_admin?(user, params) do
    case Map.get(params, "owner_id") do
      nil -> false
      owner_id -> Jutsu.RBAC.user_has_permission?(user.id, "actions:admin", "repo", owner_id)
    end
  end
end
