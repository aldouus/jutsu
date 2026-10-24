defmodule JutsuWeb.CommitDiffController do
  use JutsuWeb, :controller

  alias Jutsu.Repos.Commits
  alias Jutsu.Git.Storage

  action_fallback JutsuWeb.FallbackController

  tags ["commits"]

  operation :show,
    operation_id: "get_commit_diff",
    summary: "Get diff content for a commit",
    parameters: [
      id: [in: :path, description: "Commit ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "Diff content",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                files: %{
                  type: :array,
                  items: %{
                    type: :object,
                    properties: %{
                      path: %{type: :string},
                      status: %{type: :string},
                      hunks: %{
                        type: :array,
                        items: %{
                          type: :object,
                          properties: %{
                            header: %{type: :string},
                            lines: %{type: :array, items: %{type: :string}}
                          }
                        }
                      }
                    }
                  }
                }
              }
            }
          ]
        }
      ],
      not_found: [description: "Commit not found"]
    ]

  def show(conn, %{"id" => id}) do
    with {:ok, commit} <- get_commit(id) do
      JutsuWeb.Plugs.Authorize.with_repo(conn, :read_repository, commit.repository_id, fn conn,
                                                                                          repo ->
        case Storage.commit_diff_hunks(repo.url, commit.sha) do
          {:ok, diff_data} -> json(conn, diff_data)
          {:error, _} -> {:error, :not_found}
        end
      end)
    end
  end

  defp get_commit(id) do
    case Commits.get_by_change_id(id) do
      {:ok, commit} ->
        {:ok, commit}

      {:error, :not_found} ->
        try do
          {:ok, Commits.get!(id)}
        rescue
          Ecto.NoResultsError -> {:error, :not_found}
        end
    end
  end
end
