defmodule JutsuWeb.TeamController do
  use JutsuWeb, :controller

  alias JutsuWeb.Schemas.Accounts.TeamSchema
  alias Jutsu.Accounts
  alias Jutsu.Accounts.Team

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:index, :create, :show, :update, :delete]

  tags ["teams"]

  operation :index,
    operation_id: "list_teams",
    summary: "List teams",
    security: [%{"bearer" => []}],
    parameters: [
      limit: [
        in: :query,
        description: "Maximum number of results to return (default 50, max 100)",
        schema: %{type: :integer},
        required: false
      ],
      cursor: [
        in: :query,
        description: "Pagination cursor from a previous response's next_cursor",
        schema: %{type: :string},
        required: false
      ]
    ],
    responses: [
      ok: [
        description: "Teams",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: %{type: :array, items: TeamSchema.json_schema()},
                next_cursor: %{type: [:string, :null]}
              },
              required: [:data, :next_cursor]
            }
          ]
        }
      ]
    ]

  def index(conn, params) do
    %{entries: teams, next_cursor: next} = Accounts.list_teams_paginated(params)
    render(conn, :index, teams: teams, next_cursor: next)
  end

  operation :create,
    operation_id: "create_team",
    summary: "Create team",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              slug: %{type: :string},
              email: %{type: :string, format: :email}
            },
            required: [:name, :slug, :email]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: TeamSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    team_params = Map.get(params, "team", params)

    with {:ok, %Team{} = team} <- Accounts.create_team(team_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/teams/#{team}")
      |> render(:show, team: team)
    end
  end

  operation :show,
    operation_id: "get_team",
    summary: "Get team",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "Team ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Team",
        content: %{"application/json" => [schema: TeamSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    team = Accounts.get_team!(id)
    render(conn, :show, team: team)
  end

  operation :update,
    operation_id: "update_team",
    summary: "Update team",
    security: [%{"bearer" => []}],
    parameters: [
      id: [
        in: :path,
        description: "Team ID",
        schema: %{type: :string},
        required: true
      ]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              slug: %{type: :string},
              email: %{type: :string, format: :email}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Team",
        content: %{"application/json" => [schema: TeamSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    team = Accounts.get_team!(id)
    team_params = params |> Map.get("team", params) |> Map.delete("id")

    with {:ok, %Team{} = team} <- Accounts.update_team(team, team_params) do
      render(conn, :show, team: team)
    end
  end

  operation :delete,
    operation_id: "delete_team",
    summary: "Delete team",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "Team ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    team = Accounts.get_team!(id)

    with {:ok, %Team{}} <- Accounts.delete_team(team) do
      send_resp(conn, :no_content, "")
    end
  end
end
