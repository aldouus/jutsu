defmodule Jutsu.Repos.PullRequests do
  @moduledoc """
  Context for managing pull requests and related resources.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{Repository, PullRequest, PullRequestAssignee, PullRequestReview}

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
  def list_visible_to_user(user, repository_id, opts \\ %{}) do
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
  Creates a pull_request.
  """
  def create(attrs \\ %{}) do
    %PullRequest{}
    |> PullRequest.changeset(attrs)
    |> Repo.insert()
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
    |> PullRequestReview.changeset(attrs)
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
