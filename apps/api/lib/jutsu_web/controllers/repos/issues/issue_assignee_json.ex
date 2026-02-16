defmodule JutsuWeb.IssueAssigneeJSON do
  alias Jutsu.Repos.IssueAssignee

  @doc """
  Renders a list of issue_assignees.
  """
  def index(%{issue_assignees: issue_assignees}) do
    %{data: for(issue_assignee <- issue_assignees, do: data(issue_assignee))}
  end

  @doc """
  Renders a single issue_assignee.
  """
  def show(%{issue_assignee: issue_assignee}) do
    %{data: data(issue_assignee)}
  end

  defp data(%IssueAssignee{} = issue_assignee) do
    %{
      id: issue_assignee.id
    }
  end
end
