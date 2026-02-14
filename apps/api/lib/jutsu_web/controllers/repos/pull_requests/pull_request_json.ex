defmodule JutsuWeb.PullRequestJSON do
  alias Jutsu.Repos.PullRequest
  alias JutsuWeb.Helpers.ViewerPermissions

  @doc """
  Renders a list of pull_requests.
  """
  def index(%{pull_requests: pull_requests, current_user: current_user, repository: repo} = assigns) do
    %{data: for(pull_request <- pull_requests, do: data(pull_request, current_user, repo))}
    |> maybe_cursor(assigns)
  end

  def index(%{pull_requests: pull_requests} = assigns) do
    %{data: for(pull_request <- pull_requests, do: data(pull_request, nil, nil))}
    |> maybe_cursor(assigns)
  end

  @doc """
  Renders a single pull_request.
  """
  def show(%{pull_request: pull_request, current_user: current_user, repository: repo}) do
    %{data: data(pull_request, current_user, repo)}
  end

  def show(%{pull_request: pull_request, current_user: current_user}) do
    %{data: data(pull_request, current_user, nil)}
  end

  def show(%{pull_request: pull_request}) do
    %{data: data(pull_request, nil, nil)}
  end

  defp data(%PullRequest{} = pull_request, current_user, repo) do
    base = %{
      id: pull_request.id,
      number: pull_request.number,
      title: pull_request.title,
      status: pull_request.status,
      merged_at: pull_request.merged_at,
      closed_at: pull_request.closed_at,
      repository_id: pull_request.repository_id,
      author_id: pull_request.author_id,
      source_bookmark_id: pull_request.source_bookmark_id,
      target_bookmark_id: pull_request.target_bookmark_id,
      description_file_id: pull_request.description_file_id,
      merged_by: pull_request.merged_by,
      inserted_at: pull_request.inserted_at,
      updated_at: pull_request.updated_at
    }

    viewer_permissions = ViewerPermissions.for_pull_request(current_user, repo)
    Map.put(base, :viewer_permissions, viewer_permissions)
  end

  defp maybe_cursor(payload, %{next_cursor: nil}), do: payload

  defp maybe_cursor(payload, %{next_cursor: cursor}) when is_binary(cursor) do
    Map.put(payload, :next_cursor, cursor)
  end

  defp maybe_cursor(payload, _), do: payload
end
