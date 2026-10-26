defmodule Jutsu.Repos.PullRequests do
  @moduledoc """
  Context for managing pull requests and related resources.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{
    Repository,
    Bookmark,
    Commit,
    PullRequest,
    PullRequestAssignee,
    PullRequestReview,
    ReviewComment
  }

  alias Jutsu.Git.Storage

  @doc """
  Returns the list of pull requests for a repository with pagination.
  """
  def list_by_repository_paginated(repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from p in PullRequest,
        where: p.repository_id == ^repository_id,
        order_by: [asc: p.inserted_at, asc: p.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from p in base, where: p.inserted_at > ^dt or (p.inserted_at == ^dt and p.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)

    if length(entries) > limit do
      trimmed = Enum.take(entries, limit)
      last = List.last(trimmed)

      %{
        entries: trimmed,
        next_cursor:
          Jutsu.Pagination.encode_cursor(%{
            "inserted_at" => DateTime.to_iso8601(last.inserted_at),
            "id" => last.id
          })
      }
    else
      %{entries: entries, next_cursor: nil}
    end
  end

  @doc """
  Returns pull requests visible to a user for a repository.
  """
  def list_visible_to_user(user, repository_id, opts \\ %{})

  def list_visible_to_user(nil, repository_id, opts) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from p in PullRequest,
        join: r in Repository,
        on: r.id == p.repository_id,
        where: p.repository_id == ^repository_id and r.visibility == ^:public,
        order_by: [asc: p.inserted_at, asc: p.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from p in base, where: p.inserted_at > ^dt or (p.inserted_at == ^dt and p.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
  end

  def list_visible_to_user(user, repository_id, opts) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    repo_scope_q =
      from r in Repository,
        as: :repo,
        where:
          r.id == ^repository_id and
            (r.visibility == ^:public or
               exists(
                 subquery(
                   from ur in Jutsu.RBAC.UserRole,
                     where:
                       ur.user_id == ^user.id and ur.scope_type == "repo" and
                         ur.scope_id == ^repository_id,
                     select: 1
                 )
               ) or
               exists(
                 subquery(
                   from rc in Jutsu.Repos.RepositoryCollaborator,
                     where:
                       rc.subject_type == "user" and rc.subject_id == ^user.id and
                         rc.repository_id == ^repository_id,
                     select: 1
                 )
               ))

    base =
      if Jutsu.RBAC.user_has_role?(user.id, "admin", "system", nil) do
        from p in PullRequest,
          where: p.repository_id == ^repository_id,
          order_by: [asc: p.inserted_at, asc: p.id],
          limit: ^(limit + 1)
      else
        from p in PullRequest,
          where: p.repository_id == ^repository_id and exists(subquery(repo_scope_q)),
          order_by: [asc: p.inserted_at, asc: p.id],
          limit: ^(limit + 1)
      end

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from p in base, where: p.inserted_at > ^dt or (p.inserted_at == ^dt and p.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
  end

  @doc """
  Gets a single pull_request.

  Raises `Ecto.NoResultsError` if the Pull request does not exist.
  """
  def get!(id), do: Repo.get!(PullRequest, id)

  @doc """
  Creates a pull_request with an auto-assigned sequential number.
  """
  def create(attrs \\ %{}) do
    repository_id = attrs["repository_id"] || attrs[:repository_id]

    next_number =
      if repository_id do
        get_next_number(repository_id)
      else
        1
      end

    attrs_with_number =
      if Enum.any?(Map.keys(attrs), &is_atom/1) do
        Map.put(attrs, :number, next_number)
      else
        Map.put(attrs, "number", next_number)
      end

    %PullRequest{}
    |> PullRequest.create_changeset(attrs_with_number)
    |> Repo.insert()
  end

  defp get_next_number(repository_id) do
    query =
      from p in PullRequest,
        where: p.repository_id == ^repository_id,
        select: coalesce(max(p.number), 0)

    (Repo.one(query) || 0) + 1
  end

  @doc """
  Updates a pull_request.
  """
  def update(%PullRequest{} = pull_request, attrs) do
    pull_request
    |> PullRequest.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a pull_request.
  """
  def delete(%PullRequest{} = pull_request) do
    Repo.delete(pull_request)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking pull_request changes.
  """
  def change(%PullRequest{} = pull_request, attrs \\ %{}) do
    PullRequest.changeset(pull_request, attrs)
  end

  @doc """
  Merges a pull request.

  Options:
    - `:strategy` - One of `:merge` (default), `:rebase`, or `:squash`

  Returns `{:error, :already_merged}` if the PR is already merged.
  Returns `{:error, :pr_not_open}` if the PR is not in "open" status.
  """
  def merge(pull_request, user, opts \\ [])

  def merge(%PullRequest{status: "merged"} = _pr, _user, _opts), do: {:error, :already_merged}

  def merge(%PullRequest{status: status} = _pr, _user, _opts) when status != "open",
    do: {:error, :pr_not_open}

  def merge(%PullRequest{} = pr, user, opts) do
    strategy = Keyword.get(opts, :strategy, :merge)
    source_bookmark = Repo.get!(Bookmark, pr.source_bookmark_id)
    target_bookmark = Repo.get!(Bookmark, pr.target_bookmark_id)
    repository = Repo.get!(Repository, pr.repository_id)

    source_sha = Repo.get!(Commit, source_bookmark.head_commit_id).sha
    target_sha = Repo.get!(Commit, target_bookmark.head_commit_id).sha

    message = build_merge_message(pr, strategy)

    with {:ok, merge_commit_sha} <-
           Storage.merge_branches(
             repository.url,
             source_sha,
             target_sha,
             message,
             strategy
           ),
         :ok <-
           Storage.update_ref(
             repository.url,
             "refs/heads/#{target_bookmark.name}",
             merge_commit_sha
           ),
         {:ok, merge_commit} <-
           Repo.insert(
             Commit.changeset(%Commit{}, %{
               sha: merge_commit_sha,
               message: message,
               committed_at: DateTime.utc_now(),
               repository_id: repository.id,
               author_id: user.id,
               author_name: user.username,
               author_email: user.email
             })
           ),
         {:ok, _bookmark} <-
           target_bookmark
           |> Bookmark.changeset(%{head_commit_id: merge_commit.id})
           |> Repo.update() do
      now = DateTime.utc_now()

      pr
      |> PullRequest.merge_changeset(%{
        status: "merged",
        merged_at: now,
        merged_by: user.id
      })
      |> Repo.update()
    end
  end

  defp build_merge_message(pr, :merge), do: "Merge pull request: #{pr.title}"
  defp build_merge_message(pr, :rebase), do: "#{pr.title}"
  defp build_merge_message(pr, :squash), do: "#{pr.title} (squashed)"

  @doc """
  Returns the list of commits in a pull request (between target and source bookmarks).
  """
  def list_pr_commits(%PullRequest{} = pr) do
    source_bookmark = Repo.get!(Bookmark, pr.source_bookmark_id)
    target_bookmark = Repo.get!(Bookmark, pr.target_bookmark_id)
    repository = Repo.get!(Repository, pr.repository_id)

    source_sha = Repo.get!(Commit, source_bookmark.head_commit_id).sha
    target_sha = Repo.get!(Commit, target_bookmark.head_commit_id).sha

    Storage.list_commits_between(
      repository.url,
      target_sha,
      source_sha
    )
  end

  @doc """
  Returns the list of changed files in a pull request (between target and source bookmarks).
  """
  def list_pr_files(%PullRequest{} = pr) do
    source_bookmark = Repo.get!(Bookmark, pr.source_bookmark_id)
    target_bookmark = Repo.get!(Bookmark, pr.target_bookmark_id)
    repository = Repo.get!(Repository, pr.repository_id)

    source_sha = Repo.get!(Commit, source_bookmark.head_commit_id).sha
    target_sha = Repo.get!(Commit, target_bookmark.head_commit_id).sha

    Storage.diff_between(
      repository.url,
      target_sha,
      source_sha
    )
  end

  @doc """
  Returns the diff for a specific file in a pull request.
  """
  def get_pr_file_diff(%PullRequest{} = pr, file_path) do
    source_bookmark = Repo.get!(Bookmark, pr.source_bookmark_id)
    target_bookmark = Repo.get!(Bookmark, pr.target_bookmark_id)
    repository = Repo.get!(Repository, pr.repository_id)

    source_sha = Repo.get!(Commit, source_bookmark.head_commit_id).sha
    target_sha = Repo.get!(Commit, target_bookmark.head_commit_id).sha

    Storage.get_file_diff(
      repository.url,
      target_sha,
      source_sha,
      file_path
    )
  end

  # Pull Request Assignees

  @doc """
  Returns the list of pull_request_assignees.
  """
  def list_assignees do
    Repo.all(PullRequestAssignee)
  end

  @doc """
  Gets a single pull_request_assignee.

  Raises `Ecto.NoResultsError` if the Pull request assignee does not exist.
  """
  def get_assignee!(id), do: Repo.get!(PullRequestAssignee, id)

  @doc """
  Creates a pull_request_assignee.
  """
  def create_assignee(attrs \\ %{}) do
    %PullRequestAssignee{}
    |> PullRequestAssignee.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a pull_request_assignee.
  """
  def update_assignee(%PullRequestAssignee{} = pull_request_assignee, attrs) do
    pull_request_assignee
    |> PullRequestAssignee.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a pull_request_assignee.
  """
  def delete_assignee(%PullRequestAssignee{} = pull_request_assignee) do
    Repo.delete(pull_request_assignee)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking pull_request_assignee changes.
  """
  def change_assignee(%PullRequestAssignee{} = pull_request_assignee, attrs \\ %{}) do
    PullRequestAssignee.changeset(pull_request_assignee, attrs)
  end

  # Pull Request Reviews

  @doc """
  Returns the list of pull_request_reviews.
  """
  def list_reviews do
    Repo.all(PullRequestReview)
  end

  @doc """
  Gets a single pull_request_review.

  Raises `Ecto.NoResultsError` if the Pull request review does not exist.
  """
  def get_review!(id), do: Repo.get!(PullRequestReview, id)

  @doc """
  Creates a pull_request_review.
  """
  def create_review(attrs \\ %{}) do
    %PullRequestReview{}
    |> PullRequestReview.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a pull_request_review.
  """
  def update_review(%PullRequestReview{} = pull_request_review, attrs) do
    pull_request_review
    |> PullRequestReview.update_changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a pull_request_review.
  """
  def delete_review(%PullRequestReview{} = pull_request_review) do
    Repo.delete(pull_request_review)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking pull_request_review changes.
  """
  def change_review(%PullRequestReview{} = pull_request_review, attrs \\ %{}) do
    PullRequestReview.changeset(pull_request_review, attrs)
  end

  # Review Comments

  @doc """
  Returns the list of review comments for a pull request with pagination.
  """
  def list_comments_by_pull_request_paginated(pull_request_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from c in ReviewComment,
        where: c.pull_request_id == ^pull_request_id,
        order_by: [asc: c.inserted_at, asc: c.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from c in base, where: c.inserted_at > ^dt or (c.inserted_at == ^dt and c.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
  end

  @doc """
  Gets a single review comment.

  Raises `Ecto.NoResultsError` if the ReviewComment does not exist.
  """
  def get_comment!(id), do: Repo.get!(ReviewComment, id)

  @doc """
  Creates a review comment.
  """
  def create_comment(attrs \\ %{}) do
    %ReviewComment{}
    |> ReviewComment.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates a review comment.
  """
  def update_comment(%ReviewComment{} = review_comment, attrs) do
    review_comment
    |> ReviewComment.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes a review comment.
  """
  def delete_comment(%ReviewComment{} = review_comment) do
    Repo.delete(review_comment)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking review comment changes.
  """
  def change_comment(%ReviewComment{} = review_comment, attrs \\ %{}) do
    ReviewComment.changeset(review_comment, attrs)
  end

  # Private helpers

  defp return_page(entries, limit) do
    if length(entries) > limit do
      trimmed = Enum.take(entries, limit)
      last = List.last(trimmed)

      %{
        entries: trimmed,
        next_cursor:
          Jutsu.Pagination.encode_cursor(%{
            "inserted_at" => DateTime.to_iso8601(last.inserted_at),
            "id" => last.id
          })
      }
    else
      %{entries: entries, next_cursor: nil}
    end
  end
end
