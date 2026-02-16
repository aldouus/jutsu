defmodule Jutsu.Git.RepoDeletionWorker do
  @moduledoc """
  Oban worker that performs batched deletion of a repository's data.

  Deletes rows in batches to avoid long-running transactions that would
  time out on large repositories (e.g. millions of commits).
  """

  use Oban.Worker,
    queue: :deletions,
    max_attempts: 3,
    unique: [period: 300, fields: [:args], keys: [:repository_id], states: [:available, :scheduled, :executing, :retryable]]

  alias Jutsu.Repo
  alias Jutsu.Repos

  require Logger

  @batch_size 10_000

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"repository_id" => repo_id, "repository_url" => repo_url}}) do
    case Repo.get(Jutsu.Repos.Repository, repo_id) do
      nil ->
        # Already deleted, clean up filesystem just in case
        Jutsu.Git.Storage.delete_repo(repo_url)
        :ok

      repository ->
        do_delete(repository)
    end
  end

  defp do_delete(repository) do
    repo_id = repository.id

    with :ok <- set_status(repository, "deleting"),
         :ok <- delete_in_batches("commit_parents", "commit_id", repo_id),
         :ok <- delete_in_batches("commit_files", "commit_id", repo_id),
         :ok <- nullify_bookmark_heads(repo_id),
         :ok <- delete_in_batches("commits", "repository_id", repo_id),
         :ok <- delete_in_batches("files", "repository_id", repo_id),
         :ok <- delete_small_tables(repo_id),
         :ok <- delete_repository_row(repo_id) do
      Jutsu.Git.Storage.delete_repo(repository.url)
      Logger.info("Repository #{repository.url} (#{repo_id}) deleted successfully")
      :ok
    else
      {:error, reason} ->
        Logger.error("Repository deletion failed for #{repository.url}: #{inspect(reason)}")
        set_status(repository, "failed")
        {:error, reason}
    end
  end

  # Batched delete for tables that join to commits via commit_id
  defp delete_in_batches(table, "commit_id", repo_id) do
    sql = """
    DELETE FROM #{table}
    WHERE id IN (
      SELECT t.id FROM #{table} t
      INNER JOIN commits c ON c.id = t.commit_id
      WHERE c.repository_id = $1
      LIMIT #{@batch_size}
    )
    """

    do_batched_delete(sql, repo_id)
  end

  # Batched delete for tables with a direct repository_id column
  defp delete_in_batches(table, "repository_id", repo_id) do
    sql = """
    DELETE FROM #{table}
    WHERE id IN (
      SELECT id FROM #{table}
      WHERE repository_id = $1
      LIMIT #{@batch_size}
    )
    """

    do_batched_delete(sql, repo_id)
  end

  defp do_batched_delete(sql, repo_id) do
    {:ok, uuid} = Ecto.UUID.dump(repo_id)

    case Repo.query(sql, [uuid]) do
      {:ok, %{num_rows: 0}} ->
        :ok

      {:ok, %{num_rows: n}} when n < @batch_size ->
        :ok

      {:ok, _} ->
        do_batched_delete(sql, repo_id)

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp nullify_bookmark_heads(repo_id) do
    {:ok, uuid} = Ecto.UUID.dump(repo_id)

    sql = """
    UPDATE bookmarks SET head_commit_id = NULL
    WHERE repository_id = $1 AND head_commit_id IS NOT NULL
    """

    case Repo.query(sql, [uuid]) do
      {:ok, _} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  defp delete_small_tables(repo_id) do
    {:ok, uuid} = Ecto.UUID.dump(repo_id)

    # Order matters: delete children before parents
    # reactions -> review_comments -> pull_request_reviews -> pull_request_assignees -> pull_requests
    # comments (issue + PR) -> issue_assignees -> issues
    # bookmarks, repository_collaborators, repository_stars, user_roles (repo-scoped)

    small_table_queries = [
      # Reactions on review comments for this repo's PRs
      """
      DELETE FROM reactions WHERE review_comment_id IN (
        SELECT rc.id FROM review_comments rc
        INNER JOIN pull_requests pr ON pr.id = rc.pull_request_id
        WHERE pr.repository_id = $1
      )
      """,
      # Review comments
      """
      DELETE FROM review_comments WHERE pull_request_id IN (
        SELECT id FROM pull_requests WHERE repository_id = $1
      )
      """,
      # Comments (on issues and PRs)
      """
      DELETE FROM comments WHERE issue_id IN (
        SELECT id FROM issues WHERE repository_id = $1
      )
      """,
      """
      DELETE FROM comments WHERE pull_request_id IN (
        SELECT id FROM pull_requests WHERE repository_id = $1
      )
      """,
      # Assignees
      "DELETE FROM issue_assignees WHERE issue_id IN (SELECT id FROM issues WHERE repository_id = $1)",
      "DELETE FROM pull_request_assignees WHERE pull_request_id IN (SELECT id FROM pull_requests WHERE repository_id = $1)",
      # Reviews
      "DELETE FROM pull_request_reviews WHERE pull_request_id IN (SELECT id FROM pull_requests WHERE repository_id = $1)",
      # Issues and PRs
      "DELETE FROM issues WHERE repository_id = $1",
      "DELETE FROM pull_requests WHERE repository_id = $1",
      # Bookmarks
      "DELETE FROM bookmarks WHERE repository_id = $1",
      # Collaborators, stars, roles
      "DELETE FROM repository_collaborators WHERE repository_id = $1",
      "DELETE FROM repository_stars WHERE repository_id = $1",
      "DELETE FROM user_roles WHERE scope_type = 'repo' AND scope_id = $1"
    ]

    Enum.reduce_while(small_table_queries, :ok, fn sql, :ok ->
      case Repo.query(sql, [uuid]) do
        {:ok, _} -> {:cont, :ok}
        {:error, reason} -> {:halt, {:error, reason}}
      end
    end)
  end

  defp delete_repository_row(repo_id) do
    {:ok, uuid} = Ecto.UUID.dump(repo_id)

    # Clear the default_bookmark_id FK before deleting
    case Repo.query("UPDATE repositories SET default_bookmark_id = NULL WHERE id = $1", [uuid]) do
      {:ok, _} ->
        case Repo.query("DELETE FROM repositories WHERE id = $1", [uuid]) do
          {:ok, _} -> :ok
          {:error, reason} -> {:error, reason}
        end

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp set_status(repository, status) do
    case Repos.update_repository(repository, %{"deletion_status" => status}) do
      {:ok, _} -> :ok
      {:error, reason} -> {:error, {:status_update_failed, reason}}
    end
  end
end
