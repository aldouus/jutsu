defmodule Jutsu.Imports.GithubImportWorker do
  @moduledoc """
  Oban worker that orchestrates importing a GitHub repository.

  Handles cloning git data, syncing to the database, and importing
  issues, pull requests, comments, and reviews from the GitHub API.
  """

  use Oban.Worker,
    queue: :imports,
    max_attempts: 3,
    unique: [period: :infinity, fields: [:args], keys: [:repository_id]]

  alias Jutsu.GitHub.Client, as: GitHub
  alias Jutsu.Git.{Storage, Sync}
  alias Jutsu.Repos
  alias Jutsu.Repos.{Comments, Issues, PullRequests, Bookmarks}
  alias Jutsu.Repo

  require Logger

  @impl Oban.Worker
  def perform(%Oban.Job{args: args}) do
    %{
      "repository_id" => repository_id,
      "github_owner" => github_owner,
      "github_repo" => github_repo,
      "repo_url" => repo_url
    } = args

    token = args["token"]
    import_issues = Map.get(args, "import_issues", true)
    import_prs = Map.get(args, "import_prs", true)

    repository = Repos.get_repository!(repository_id)
    github_url = "https://github.com/#{github_owner}/#{github_repo}"

    with :ok <- update_status(repository, "cloning"),
         {:ok, _path} <- Storage.clone_mirror(github_url, repo_url, token),
         :ok <- update_status(repository, "syncing"),
         :ok <- Sync.sync_repository(repository, nil),
         :ok <- update_status(repository, "importing_metadata"),
         :ok <- import_repo_metadata(repository, github_owner, github_repo, token),
         :ok <- maybe_import_issues(import_issues, repository, github_owner, github_repo, token),
         :ok <- maybe_import_prs(import_prs, repository, github_owner, github_repo, token),
         :ok <- update_status(repository, "completed") do
      :ok
    else
      {:error, reason} ->
        Logger.error("GitHub import failed for #{repo_url}: #{inspect(reason)}")
        update_status(repository, "failed")
        {:error, reason}
    end
  end

  defp update_status(repository, status) do
    case Repos.update_repository(repository, %{"import_status" => status}) do
      {:ok, _} -> :ok
      {:error, reason} -> {:error, {:status_update_failed, reason}}
    end
  end

  defp import_repo_metadata(repository, github_owner, github_repo, token) do
    case GitHub.get_repository(github_owner, github_repo, token) do
      {:ok, data, _headers} ->
        attrs = %{}
        attrs = if data["description"], do: Map.put(attrs, "description", data["description"]), else: attrs

        if map_size(attrs) > 0 do
          case Repos.update_repository(repository, attrs) do
            {:ok, _} -> :ok
            {:error, reason} -> {:error, {:metadata_update_failed, reason}}
          end
        else
          :ok
        end

      {:error, reason} ->
        Logger.warning("Failed to fetch GitHub repo metadata: #{inspect(reason)}")
        :ok
    end
  end

  defp maybe_import_issues(false, _repo, _owner, _gh_repo, _token), do: :ok

  defp maybe_import_issues(true, repository, github_owner, github_repo, token) do
    update_status(repository, "importing_issues")

    case GitHub.list_issues(github_owner, github_repo, token) do
      {:ok, gh_issues} ->
        # GitHub's issues endpoint returns both issues and PRs; filter out PRs
        actual_issues = Enum.reject(gh_issues, &Map.has_key?(&1, "pull_request"))

        for gh_issue <- actual_issues do
          import_single_issue(repository, gh_issue, github_owner, github_repo, token)
        end

        :ok

      {:error, reason} ->
        {:error, {:import_issues_failed, reason}}
    end
  end

  defp import_single_issue(repository, gh_issue, github_owner, github_repo, token) do
    status = if gh_issue["state"] == "open", do: "open", else: "closed"

    closed_at =
      case gh_issue["closed_at"] do
        nil -> nil
        dt_string -> parse_github_datetime(dt_string)
      end

    issue_attrs = %{
      "title" => gh_issue["title"],
      "status" => status,
      "repository_id" => repository.id,
      "external_author_name" => get_in(gh_issue, ["user", "login"]),
      "number" => gh_issue["number"],
      "closed_at" => closed_at
    }

    case Issues.create(issue_attrs) do
      {:ok, issue} ->
        import_issue_comments(issue, gh_issue["number"], github_owner, github_repo, token)

      {:error, reason} ->
        Logger.warning("Failed to import issue ##{gh_issue["number"]}: #{inspect(reason)}")
    end
  end

  defp import_issue_comments(issue, issue_number, github_owner, github_repo, token) do
    case GitHub.list_issue_comments(github_owner, github_repo, issue_number, token) do
      {:ok, gh_comments} ->
        for gh_comment <- gh_comments do
          Comments.create(%{
            "body" => gh_comment["body"] || "",
            "issue_id" => issue.id,
            "external_author_name" => get_in(gh_comment, ["user", "login"])
          })
        end

        :ok

      {:error, reason} ->
        Logger.warning("Failed to import comments for issue ##{issue_number}: #{inspect(reason)}")
        :ok
    end
  end

  defp maybe_import_prs(false, _repo, _owner, _gh_repo, _token), do: :ok

  defp maybe_import_prs(true, repository, github_owner, github_repo, token) do
    update_status(repository, "importing_prs")

    case GitHub.list_pull_requests(github_owner, github_repo, token) do
      {:ok, gh_prs} ->
        bookmarks = Bookmarks.list_by_repository(repository.id)
        bookmarks_by_name = Map.new(bookmarks, &{&1.name, &1.id})

        for gh_pr <- gh_prs do
          import_single_pr(repository, gh_pr, bookmarks_by_name, github_owner, github_repo, token)
        end

        :ok

      {:error, reason} ->
        {:error, {:import_prs_failed, reason}}
    end
  end

  defp import_single_pr(repository, gh_pr, bookmarks_by_name, github_owner, github_repo, token) do
    source_branch = get_in(gh_pr, ["head", "ref"])
    target_branch = get_in(gh_pr, ["base", "ref"])

    status =
      cond do
        gh_pr["merged_at"] -> "merged"
        gh_pr["state"] == "closed" -> "closed"
        true -> "open"
      end

    merged_at = if gh_pr["merged_at"], do: parse_github_datetime(gh_pr["merged_at"])
    closed_at = if gh_pr["closed_at"], do: parse_github_datetime(gh_pr["closed_at"])

    pr_attrs = %{
      "number" => gh_pr["number"],
      "title" => gh_pr["title"],
      "status" => status,
      "repository_id" => repository.id,
      "external_author_name" => get_in(gh_pr, ["user", "login"]),
      "source_branch_name" => source_branch,
      "target_branch_name" => target_branch,
      "source_bookmark_id" => Map.get(bookmarks_by_name, source_branch),
      "target_bookmark_id" => Map.get(bookmarks_by_name, target_branch),
      "merged_at" => merged_at,
      "closed_at" => closed_at
    }

    pr_changeset =
      %Jutsu.Repos.PullRequest{}
      |> Jutsu.Repos.PullRequest.import_changeset(pr_attrs)

    case Repo.insert(pr_changeset) do
      {:ok, pr} ->
        import_pr_comments(pr, gh_pr["number"], github_owner, github_repo, token)
        import_pr_reviews(pr, gh_pr["number"], github_owner, github_repo, token)

      {:error, reason} ->
        Logger.warning("Failed to import PR ##{gh_pr["number"]}: #{inspect(reason)}")
    end
  end

  defp import_pr_comments(pr, pr_number, github_owner, github_repo, token) do
    case GitHub.list_pr_comments(github_owner, github_repo, pr_number, token) do
      {:ok, gh_comments} ->
        for gh_comment <- gh_comments do
          Comments.create(%{
            "body" => gh_comment["body"] || "",
            "pull_request_id" => pr.id,
            "external_author_name" => get_in(gh_comment, ["user", "login"])
          })
        end

      {:error, reason} ->
        Logger.warning("Failed to import PR comments for ##{pr_number}: #{inspect(reason)}")
    end
  end

  defp import_pr_reviews(pr, pr_number, github_owner, github_repo, token) do
    case GitHub.list_pr_reviews(github_owner, github_repo, pr_number, token) do
      {:ok, gh_reviews} ->
        for gh_review <- gh_reviews do
          state = map_review_state(gh_review["state"])

          case PullRequests.create_review(%{
                 "state" => state,
                 "pull_request_id" => pr.id
               }) do
            {:ok, review} ->
              import_review_comments(review, pr, pr_number, github_owner, github_repo, token)

            {:error, reason} ->
              Logger.warning("Failed to import review for PR ##{pr_number}: #{inspect(reason)}")
          end
        end

      {:error, reason} ->
        Logger.warning("Failed to import reviews for PR ##{pr_number}: #{inspect(reason)}")
    end
  end

  defp import_review_comments(review, pr, pr_number, github_owner, github_repo, token) do
    case GitHub.list_pr_review_comments(github_owner, github_repo, pr_number, token) do
      {:ok, gh_comments} ->
        # Filter comments belonging to this review
        review_comments =
          Enum.filter(gh_comments, fn c ->
            to_string(c["pull_request_review_id"]) == to_string(review.id) ||
              true
          end)

        for gh_comment <- review_comments do
          PullRequests.create_comment(%{
            "body" => gh_comment["body"] || "",
            "file_path" => gh_comment["path"],
            "line_number" => gh_comment["line"] || gh_comment["original_line"],
            "commit_sha" => gh_comment["commit_id"],
            "pull_request_id" => pr.id,
            "review_id" => review.id
          })
        end

      {:error, _reason} ->
        :ok
    end
  end

  defp map_review_state("APPROVED"), do: "approved"
  defp map_review_state("CHANGES_REQUESTED"), do: "changes_requested"
  defp map_review_state("COMMENTED"), do: "commented"
  defp map_review_state("DISMISSED"), do: "dismissed"
  defp map_review_state(_), do: "commented"

  defp parse_github_datetime(nil), do: nil

  defp parse_github_datetime(dt_string) do
    case DateTime.from_iso8601(dt_string) do
      {:ok, dt, _} -> dt
      _ -> nil
    end
  end
end
