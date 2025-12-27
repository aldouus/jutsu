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
  defp authorize_read(nil, _repo), do: {:error, :unauthorized}

  defp authorize_read(user, repo) do
    if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) or
         repo.visibility == :public or
         Jutsu.RBAC.user_has_any_repo_role?(user.id, repo.id) or
         Jutsu.RBAC.user_is_repo_collaborator?(user.id, repo.id) do
      :ok
    else
      {:error, :unauthorized}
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

  operation :show_public,
    operation_id: "get_public_commit_diff",
    summary: "Get diff content for a commit in a public repository",
    parameters: [
      repository_id: [in: :path, description: "Repository ID", schema: %{type: :string, format: :uuid}, required: true],
      change_id: [in: :path, description: "jj change ID", schema: %{type: :string}, required: true]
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
      not_found: [description: "Not found"]
    ]

  def show_public(conn, %{"repository_id" => repository_id, "change_id" => change_id}) do
    with {:ok, url} <- get_public_repo_url(repository_id),
         {:ok, diff_data} <- get_jj_diff_content(url, change_id) do
      json(conn, diff_data)
    else
      {:error, :not_found} -> {:error, :not_found}
      _ -> {:error, :not_found}
    end
  end

  defp get_public_repo_url(repository_id) do
    case Repos.get_public_repository_by_id(repository_id) do
      nil -> {:error, :not_found}
      repo -> {:ok, repo.url}
    end
  end

  defp get_jj_diff_content(url, change_id) do
    repo_path = Commits.ensure_jj_initialized(url)

    # Get list of changed files
    files = case System.cmd(
      "jj",
      ["diff", "--no-pager", "-r", change_id, "--summary"],
      cd: repo_path,
      stderr_to_stdout: true,
      env: [{"JJ_CONFIG", "/dev/null"}]
    ) do
      {output, 0} ->
        output
        |> String.trim()
        |> String.split("\n", trim: true)
        |> Enum.map(&parse_diff_summary_line/1)
        |> Enum.reject(&is_nil/1)
        |> Enum.map(fn file_info ->
          # Get file contents
          old_content = get_jj_file_content(repo_path, "#{change_id}-", file_info.path)
          new_content = get_jj_file_content(repo_path, change_id, file_info.path)

          Map.merge(file_info, %{
            old_content: old_content,
            new_content: new_content
          })
        end)

      _ -> []
    end

    {:ok, %{files: files}}
  end

  defp parse_diff_summary_line(line) do
    case Regex.run(~r/^([AMD])\s+(.+)$/, line) do
      [_, status, path] ->
        %{
          path: String.trim(path),
          status: case status do
            "A" -> "added"
            "M" -> "modified"
            "D" -> "deleted"
            _ -> "modified"
          end
        }
      _ -> nil
    end
  end

  defp get_jj_file_content(repo_path, revision, path) do
    case System.cmd(
      "jj",
      ["file", "show", "-r", revision, path],
      cd: repo_path,
      stderr_to_stdout: true,
      env: [{"JJ_CONFIG", "/dev/null"}]
    ) do
      {content, 0} -> content
      _ -> nil
    end
  end
end
