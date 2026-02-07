defmodule JutsuWeb.Policies.ReviewCommentPolicy do
  @behaviour Bodyguard.Policy

  alias Jutsu.Repos.ReviewComment

  defp is_admin?(actor_id) do
    Jutsu.RBAC.user_has_role?(actor_id, "admin", "system", nil)
  end

  defp can_maintain_repo?(actor_id, repo_id) do
    Jutsu.RBAC.user_has_permission?(actor_id, "repo:admin", "repo", repo_id) or
      Jutsu.RBAC.user_has_permission?(actor_id, "repo:maintain", "repo", repo_id)
  end

  def authorize(:update_comment, %{id: actor_id}, %{comment: %ReviewComment{} = comment, repo_id: repo_id}) do
    cond do
      comment.author_id == actor_id -> :ok
      is_admin?(actor_id) -> :ok
      can_maintain_repo?(actor_id, repo_id) -> :ok
      true -> {:error, :forbidden}
    end
  end

  def authorize(:delete_comment, %{id: actor_id}, %{comment: %ReviewComment{} = comment, repo_id: repo_id}) do
    cond do
      comment.author_id == actor_id -> :ok
      is_admin?(actor_id) -> :ok
      can_maintain_repo?(actor_id, repo_id) -> :ok
      true -> {:error, :forbidden}
    end
  end

  def authorize(_action, _actor, _target), do: {:error, :forbidden}
end
