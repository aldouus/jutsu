defmodule JutsuWeb.CommitDiffController do
  use JutsuWeb, :controller

  alias Jutsu.Repos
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
                      old_content: %{type: :string},
                      new_content: %{type: :string}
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
    current_user = conn.assigns[:current_user]

    with {:ok, commit} <- get_commit(id),
         {:ok, repo} <- get_repository(commit.repository_id),
         :ok <- authorize_read(current_user, repo),
         {:ok, diff_data} <- get_diff_content(repo, commit) do
      json(conn, diff_data)
    end
  end

  defp get_commit(id) do
    # Try change_id lookup first (jj change IDs are 32 lowercase letters)
    case Commits.get_by_change_id(id) do
      {:ok, commit} ->
        {:ok, commit}

      {:error, :not_found} ->
        # Fall back to UUID lookup
        try do
          {:ok, Commits.get!(id)}
        rescue
          Ecto.NoResultsError -> {:error, :not_found}
        end
    end
  end

  defp get_repository(id) do
    try do
      {:ok, Repos.get_repository!(id)}
    rescue
      Ecto.NoResultsError -> {:error, :not_found}
    end
  end

  defp authorize_read(nil, %{visibility: :public}), do: :ok
  defp authorize_read(nil, _repo), do: {:error, :not_found}

  defp authorize_read(user, repo) do
    if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) or
         repo.visibility == :public or
         repo.owner_user_id == user.id or
         Jutsu.RBAC.user_has_any_repo_role?(user.id, repo.id) or
         Jutsu.RBAC.user_is_repo_collaborator?(user.id, repo.id) do
      :ok
    else
      {:error, :not_found}
    end
  end

  defp get_diff_content(repo, commit) do
    with {:ok, parent_sha} <- Storage.get_commit_parent(repo.url, commit.sha),
         {:ok, changed_files} <- Storage.list_changed_files(repo.url, commit.sha) do
      files =
        Enum.map(changed_files, fn %{path: path, status: status} ->
          old_content =
            if status != "added" and parent_sha do
              case Storage.get_file_at_commit(repo.url, parent_sha, path) do
                {:ok, content} -> content
                _ -> nil
              end
            else
              nil
            end

          new_content =
            if status != "deleted" do
              case Storage.get_file_at_commit(repo.url, commit.sha, path) do
                {:ok, content} -> content
                _ -> nil
              end
            else
              nil
            end

          %{
            path: path,
            status: status,
            old_content: old_content,
            new_content: new_content
          }
        end)

      {:ok, %{files: files}}
    end
  end
end
