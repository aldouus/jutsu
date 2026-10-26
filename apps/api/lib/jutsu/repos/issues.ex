defmodule Jutsu.Repos.Issues do
  @moduledoc """
  Context for managing issues and related resources.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo

  alias Jutsu.Repos.{Repository, Issue, IssueAssignee}

  @doc """
  Returns the list of issues for a repository with pagination.
  """
  def list_by_repository_paginated(repository_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from i in Issue,
        where: i.repository_id == ^repository_id,
        order_by: [asc: i.inserted_at, asc: i.id],
        limit: ^(limit + 1)

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from i in base, where: i.inserted_at > ^dt or (i.inserted_at == ^dt and i.id > ^id)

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
  Returns issues visible to a user for a repository.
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
        from i in Issue,
          where: i.repository_id == ^repository_id,
          order_by: [asc: i.inserted_at, asc: i.id],
          limit: ^(limit + 1)
      else
        from i in Issue,
          where: i.repository_id == ^repository_id and exists(subquery(repo_scope_q)),
          order_by: [asc: i.inserted_at, asc: i.id],
          limit: ^(limit + 1)
      end

    q =
      case cursor do
        %{"inserted_at" => iat, "id" => id} ->
          {:ok, dt, _} = DateTime.from_iso8601(iat)
          from i in base, where: i.inserted_at > ^dt or (i.inserted_at == ^dt and i.id > ^id)

        _ ->
          base
      end

    entries = Repo.all(q)
    return_page(entries, limit)
  end

  @doc """
  Gets a single issue.

  Raises `Ecto.NoResultsError` if the Issue does not exist.
  """
  def get!(id), do: Repo.get!(Issue, id)

  @doc """
  Creates an issue.
  """
  def create(attrs \\ %{}) do
    %Issue{}
    |> Issue.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates an issue.
  """
  def update(%Issue{} = issue, attrs) do
    issue
    |> Issue.update_changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes an issue.
  """
  def delete(%Issue{} = issue) do
    Repo.delete(issue)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking issue changes.
  """
  def change(%Issue{} = issue, attrs \\ %{}) do
    Issue.changeset(issue, attrs)
  end

  # Issue Assignees

  @doc """
  Returns the list of issue_assignees.
  """
  def list_assignees do
    Repo.all(IssueAssignee)
  end

  @doc """
  Gets a single issue_assignee.

  Raises `Ecto.NoResultsError` if the Issue assignee does not exist.
  """
  def get_assignee!(id), do: Repo.get!(IssueAssignee, id)

  @doc """
  Creates an issue_assignee.
  """
  def create_assignee(attrs \\ %{}) do
    %IssueAssignee{}
    |> IssueAssignee.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Updates an issue_assignee.
  """
  def update_assignee(%IssueAssignee{} = issue_assignee, attrs) do
    issue_assignee
    |> IssueAssignee.changeset(attrs)
    |> Repo.update()
  end

  @doc """
  Deletes an issue_assignee.
  """
  def delete_assignee(%IssueAssignee{} = issue_assignee) do
    Repo.delete(issue_assignee)
  end

  @doc """
  Returns an `%Ecto.Changeset{}` for tracking issue_assignee changes.
  """
  def change_assignee(%IssueAssignee{} = issue_assignee, attrs \\ %{}) do
    IssueAssignee.changeset(issue_assignee, attrs)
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
