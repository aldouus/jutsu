defmodule JutsuWeb.PullRequestJSON do
  alias Jutsu.Repos.PullRequest

  @doc """
  Renders a list of pull_requests.
  """
  def index(%{pull_requests: pull_requests}) do
    %{data: for(pull_request <- pull_requests, do: data(pull_request))}
  end

  @doc """
  Renders a single pull_request.
  """
  def show(%{pull_request: pull_request}) do
    %{data: data(pull_request)}
  end

  defp data(%PullRequest{} = pull_request) do
    %{
      id: pull_request.id,
      title: pull_request.title,
      status: pull_request.status,
      merged_at: pull_request.merged_at,
      closed_at: pull_request.closed_at
    }
  end
end
