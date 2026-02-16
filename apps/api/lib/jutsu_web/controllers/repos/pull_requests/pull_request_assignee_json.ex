defmodule JutsuWeb.PullRequestAssigneeJSON do
  alias Jutsu.Repos.PullRequestAssignee

  @doc """
  Renders a list of pull_request_assignees.
  """
  def index(%{pull_request_assignees: pull_request_assignees}) do
    %{data: for(pull_request_assignee <- pull_request_assignees, do: data(pull_request_assignee))}
  end

  @doc """
  Renders a single pull_request_assignee.
  """
  def show(%{pull_request_assignee: pull_request_assignee}) do
    %{data: data(pull_request_assignee)}
  end

  defp data(%PullRequestAssignee{} = pull_request_assignee) do
    %{
      id: pull_request_assignee.id
    }
  end
end
