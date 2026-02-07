defmodule JutsuWeb.IssueJSON do
  alias Jutsu.Repos.Issue
  alias JutsuWeb.Helpers.ViewerPermissions

  @doc """
  Renders a list of issues.
  """
  def index(%{issues: issues, current_user: current_user, repository: repo} = assigns) do
    %{data: for(issue <- issues, do: data(issue, current_user, repo))}
    |> maybe_cursor(assigns)
  end

  def index(%{issues: issues} = assigns) do
    %{data: for(issue <- issues, do: data(issue, nil, nil))}
    |> maybe_cursor(assigns)
  end

  @doc """
  Renders a single issue.
  """
  def show(%{issue: issue, current_user: current_user, repository: repo}) do
    %{data: data(issue, current_user, repo)}
  end

  def show(%{issue: issue, current_user: current_user}) do
    %{data: data(issue, current_user, nil)}
  end

  def show(%{issue: issue}) do
    %{data: data(issue, nil, nil)}
  end

  defp data(%Issue{} = issue, current_user, repo) do
    base = %{
      id: issue.id,
      title: issue.title,
      status: issue.status,
      closed_at: issue.closed_at,
      repository_id: issue.repository_id
    }

    viewer_permissions = ViewerPermissions.for_issue(current_user, repo)
    Map.put(base, :viewer_permissions, viewer_permissions)
  end

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end

  defp maybe_cursor(payload, _assigns), do: payload
end
