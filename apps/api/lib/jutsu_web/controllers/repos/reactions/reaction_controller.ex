defmodule JutsuWeb.ReactionController do
  use JutsuWeb, :controller

  alias Jutsu.Repos.{PullRequests, Reactions, Reaction}

  action_fallback JutsuWeb.FallbackController

  tags ["reactions"]

  operation :index,
    operation_id: "list_reactions",
    summary: "List reactions for a review comment",
    parameters: [
      review_comment_id: [
        in: :query,
        description: "Review Comment ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ]
    ],
    responses: [
      ok: [
        description: "Reactions",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: %{
                  type: :array,
                  items: %{
                    type: :object,
                    properties: %{
                      id: %{type: :string, format: :uuid},
                      emoji: %{type: :string},
                      user_id: %{type: :string, format: :uuid},
                      user: %{
                        type: :object,
                        properties: %{
                          id: %{type: :string, format: :uuid},
                          username: %{type: :string}
                        }
                      },
                      inserted_at: %{type: :string, format: :"date-time"}
                    }
                  }
                }
              }
            }
          ]
        }
      ]
    ]

  def index(conn, %{"review_comment_id" => comment_id}) do
    comment = PullRequests.get_comment!(comment_id)
    pr = PullRequests.get!(comment.pull_request_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, pr.repository_id, fn conn, _repo ->
      reactions = Reactions.list_by_review_comment(comment_id)
      render(conn, :index, reactions: reactions)
    end)
  end

  operation :create,
    operation_id: "create_reaction",
    summary: "Add a reaction to a review comment",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              review_comment_id: %{type: :string, format: :uuid},
              emoji: %{type: :string, enum: Reaction.allowed_emojis()}
            },
            required: [:review_comment_id, :emoji]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                id: %{type: :string, format: :uuid},
                emoji: %{type: :string},
                user_id: %{type: :string, format: :uuid},
                inserted_at: %{type: :string, format: :"date-time"}
              }
            }
          ]
        }
      ],
      unprocessable_entity: [description: "Validation Error"]
    ]

  def create(conn, params) do
    current_user = conn.assigns[:current_user]
    comment_id = Map.get(params, "review_comment_id")
    emoji = Map.get(params, "emoji")

    comment = PullRequests.get_comment!(comment_id)
    pr = PullRequests.get!(comment.pull_request_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, pr.repository_id, fn conn, _repo ->
      attrs = %{
        user_id: current_user.id,
        review_comment_id: comment_id,
        emoji: emoji
      }

      case Reactions.create(attrs) do
        {:ok, reaction} ->
          conn
          |> put_status(:created)
          |> render(:show, reaction: reaction)

        {:error, changeset} ->
          {:error, changeset}
      end
    end)
  end

  operation :toggle,
    operation_id: "toggle_reaction",
    summary: "Toggle a reaction (add if not exists, remove if exists)",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              review_comment_id: %{type: :string, format: :uuid},
              emoji: %{type: :string, enum: Reaction.allowed_emojis()}
            },
            required: [:review_comment_id, :emoji]
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Toggle result",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                action: %{type: :string, enum: ["created", "deleted"]},
                reaction: %{
                  type: :object,
                  properties: %{
                    id: %{type: :string, format: :uuid},
                    emoji: %{type: :string}
                  }
                }
              }
            }
          ]
        }
      ]
    ]

  def toggle(conn, params) do
    current_user = conn.assigns[:current_user]
    comment_id = Map.get(params, "review_comment_id")
    emoji = Map.get(params, "emoji")

    comment = PullRequests.get_comment!(comment_id)
    pr = PullRequests.get!(comment.pull_request_id)

    JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, pr.repository_id, fn conn, _repo ->
      case Reactions.toggle(current_user.id, comment_id, emoji) do
        {:ok, {action, reaction}} ->
          conn
          |> put_status(:ok)
          |> render(:toggle, action: action, reaction: reaction)

        {:error, changeset} ->
          {:error, changeset}
      end
    end)
  end

  operation :delete,
    operation_id: "delete_reaction",
    summary: "Remove a reaction",
    parameters: [
      id: [
        in: :path,
        description: "Reaction ID",
        schema: %{type: :string, format: :uuid},
        required: true
      ]
    ],
    responses: [
      no_content: [description: "No Content"],
      forbidden: [description: "Forbidden"]
    ]

  def delete(conn, %{"id" => id}) do
    current_user = conn.assigns[:current_user]
    reaction = Reactions.get(id)

    unless reaction do
      raise Ecto.NoResultsError, queryable: Reaction
    end

    if reaction.user_id != current_user.id do
      {:error, :forbidden}
    else
      case Reactions.delete(reaction) do
        {:ok, _} -> send_resp(conn, :no_content, "")
        {:error, changeset} -> {:error, changeset}
      end
    end
  end
end
