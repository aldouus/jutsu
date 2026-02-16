defmodule JutsuWeb.RepositoryCollaboratorController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
  alias Jutsu.Repos.RepositoryCollaborator
  alias JutsuWeb.Schemas.Repos.Collaborators.RepositoryCollaboratorSchema
  alias JutsuWeb.Plugs.Authorize

  action_fallback JutsuWeb.FallbackController

  tags ["repository_collaborators"]

  operation :index,
    operation_id: "list_repository_collaborators",
    summary: "List repository collaborators",
    security: [%{"bearer" => []}],
    parameters: [
      repository_id: [
        in: :query,
        description: "Repository ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ],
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
        description: "Repository collaborators",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                items: RepositoryCollaboratorSchema.json_schema(),
                next_cursor: %{
                  type: [:string, :null]
                }
              },
              required: [:data, :next_cursor]
            }
          ]
        }
      ],
      bad_request: [
        description: "Bad request",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                error: %{type: :string}
              }
            }
          ]
        }
      ]
    ]

  def index(conn, params) do
    with repo_id when is_binary(repo_id) <- Map.get(params, "repository_id") do
      Authorize.authorize_repo(conn, :read_repository, repo_id)

      %{entries: repository_collaborators, next_cursor: next} =
        Repos.list_repository_collaborators_by_repository_paginated(repo_id, params)

      render(conn, :index, repository_collaborators: repository_collaborators, next_cursor: next)
    else
      _ -> conn |> put_status(:bad_request) |> json(%{error: "repository_id is required"})
    end
  end

  operation :create,
    operation_id: "create_repository_collaborator",
    summary: "Create repository collaborator",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              repository_id: %{type: :string, format: :uuid},
              subject_type: %{type: :string},
              subject_id: %{type: :string, format: :uuid},
              granted_at: %{type: :string, format: :"date-time"},
              role_id: %{type: :string, format: :uuid},
              granted_by: %{type: :string, format: :uuid}
            },
            required: [:subject_type, :subject_id, :granted_at]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{"application/json" => [schema: RepositoryCollaboratorSchema.json_schema()]}
      ]
    ]

  def create(conn, params) do
    repository_collaborator_params = Map.get(params, "repository_collaborator", params)
    case Map.get(repository_collaborator_params, "repository_id") ||
           Map.get(repository_collaborator_params, :repository_id) do
      repo_id when is_binary(repo_id) ->
        Authorize.authorize_repo(conn, :write_repository, repo_id)

      _ ->
        :ok
    end

    with {:ok, %RepositoryCollaborator{} = repository_collaborator} <-
           Repos.create_repository_collaborator(repository_collaborator_params) do
      conn
      |> put_status(:created)
      |> put_resp_header("location", ~p"/api/repository_collaborators/#{repository_collaborator}")
      |> render(:show, repository_collaborator: repository_collaborator)
    end
  end

  operation :show,
    operation_id: "get_repository_collaborator",
    summary: "Get repository collaborator",
    security: [%{"bearer" => []}],
    parameters: [
      id: [
        in: :path,
        description: "Collaborator ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ]
    ],
    responses: [
      ok: [
        description: "Repository collaborator",
        content: %{"application/json" => [schema: RepositoryCollaboratorSchema.json_schema()]}
      ]
    ]

  def show(conn, %{"id" => id}) do
    repository_collaborator = Repos.get_repository_collaborator!(id)

    if repository_collaborator.repository_id,
      do:
        Authorize.authorize_repo(
          conn,
          :read_repository,
          repository_collaborator.repository_id
        )

    render(conn, :show, repository_collaborator: repository_collaborator)
  end

  operation :update,
    operation_id: "update_repository_collaborator",
    summary: "Update repository collaborator",
    security: [%{"bearer" => []}],
    parameters: [
      id: [
        in: :path,
        description: "Collaborator ID",
        schema: %{type: :string, format: :uuid},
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
              repository_id: %{type: :string, format: :uuid},
              subject_type: %{type: :string},
              subject_id: %{type: :string, format: :uuid},
              granted_at: %{type: :string, format: :"date-time"},
              role_id: %{type: :string, format: :uuid},
              granted_by: %{type: :string, format: :uuid}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Updated",
        content: %{"application/json" => [schema: RepositoryCollaboratorSchema.json_schema()]}
      ]
    ]

  def update(conn, %{"id" => id} = params) do
    repository_collaborator_params = Map.get(params, "repository_collaborator", params) |> Map.delete("id")
    repository_collaborator = Repos.get_repository_collaborator!(id)

    if repository_collaborator.repository_id,
      do:
        Authorize.authorize_repo(
          conn,
          :write_repository,
          repository_collaborator.repository_id
        )

    with {:ok, %RepositoryCollaborator{} = repository_collaborator} <-
           Repos.update_repository_collaborator(
             repository_collaborator,
             repository_collaborator_params
           ) do
      render(conn, :show, repository_collaborator: repository_collaborator)
    end
  end

  operation :delete,
    operation_id: "delete_repository_collaborator",
    summary: "Delete repository collaborator",
    security: [%{"bearer" => []}],
    parameters: [
      id: [
        in: :path,
        description: "Collaborator ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ]
    ],
    responses: [
      no_content: [description: "No Content"]
    ]

  def delete(conn, %{"id" => id}) do
    repository_collaborator = Repos.get_repository_collaborator!(id)

    if repository_collaborator.repository_id,
      do:
        Authorize.authorize_repo(
          conn,
          :write_repository,
          repository_collaborator.repository_id
        )

    with {:ok, %RepositoryCollaborator{}} <-
           Repos.delete_repository_collaborator(repository_collaborator) do
      send_resp(conn, :no_content, "")
    end
  end
end
