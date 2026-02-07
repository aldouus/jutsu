defmodule JutsuWeb.Helpers.ViewerPermissions do
  @moduledoc """
  Computes viewer permissions for resources based on the current user.
  This follows the REST API best practice of including permissions
  directly in resource responses (like GitHub's viewerCanUpdate pattern).

  IMPORTANT: Always pass preloaded repository structs to these functions
  to avoid N+1 queries when rendering lists. The authorize_repo plug
  assigns the loaded repo to conn.assigns[:authorized_repo].
  """

  alias JutsuWeb.Policies.RepoPolicy
  alias Jutsu.Repos.Repository

  @doc """
  Computes viewer permissions for a pull request.
  Pass the preloaded repository struct to avoid N+1 queries.
  """
  def for_pull_request(nil, _repo), do: anonymous_pr_permissions()
  def for_pull_request(_current_user, nil), do: anonymous_pr_permissions()

  def for_pull_request(current_user, %Repository{} = repo) do
    %{
      can_merge: check_permission(current_user, :merge_pull_request, repo),
      can_edit: check_permission(current_user, :write_repository, repo),
      can_close: check_permission(current_user, :write_repository, repo),
      can_reopen: check_permission(current_user, :write_repository, repo)
    }
  end

  @doc """
  Computes viewer permissions for a repository.
  """
  def for_repository(nil, _repo), do: anonymous_repo_permissions()
  def for_repository(_current_user, nil), do: anonymous_repo_permissions()

  def for_repository(current_user, %Repository{} = repo) do
    %{
      can_push: check_permission(current_user, :write_repository, repo),
      can_admin: check_permission(current_user, :admin_repository, repo),
      can_delete: check_permission(current_user, :delete_repository, repo)
    }
  end

  @doc """
  Computes viewer permissions for an issue.
  Pass the preloaded repository struct to avoid N+1 queries.
  """
  def for_issue(nil, _repo), do: anonymous_issue_permissions()
  def for_issue(_current_user, nil), do: anonymous_issue_permissions()

  def for_issue(current_user, %Repository{} = repo) do
    %{
      can_edit: check_permission(current_user, :write_repository, repo),
      can_close: check_permission(current_user, :write_repository, repo),
      can_reopen: check_permission(current_user, :write_repository, repo),
      can_delete: check_permission(current_user, :write_repository, repo)
    }
  end

  @doc """
  Computes viewer permissions for a review comment.
  Permissions depend on whether the user is the comment author or has repo maintain rights.
  Pass the preloaded repository struct (or repo_id for the policy check).
  """
  def for_review_comment(nil, _comment, _repo), do: anonymous_review_comment_permissions()

  def for_review_comment(current_user, comment, %Repository{} = repo) do
    for_review_comment(current_user, comment, repo.id)
  end

  def for_review_comment(current_user, comment, repo_id) when is_binary(repo_id) do
    target = %{comment: comment, repo_id: repo_id}

    %{
      can_edit: check_comment_permission(current_user, :update_comment, target),
      can_delete: check_comment_permission(current_user, :delete_comment, target)
    }
  end

  # Private helpers

  defp anonymous_pr_permissions do
    %{
      can_merge: false,
      can_edit: false,
      can_close: false,
      can_reopen: false
    }
  end

  defp anonymous_repo_permissions do
    %{
      can_push: false,
      can_admin: false,
      can_delete: false
    }
  end

  defp anonymous_issue_permissions do
    %{
      can_edit: false,
      can_close: false,
      can_reopen: false,
      can_delete: false
    }
  end

  defp anonymous_review_comment_permissions do
    %{
      can_edit: false,
      can_delete: false
    }
  end

  defp check_comment_permission(user, action, target) do
    case Bodyguard.permit(JutsuWeb.Policies.ReviewCommentPolicy, action, user, target) do
      :ok -> true
      _ -> false
    end
  end

  defp check_permission(user, action, repo) do
    case Bodyguard.permit(RepoPolicy, action, user, repo) do
      :ok -> true
      _ -> false
    end
  end
end
