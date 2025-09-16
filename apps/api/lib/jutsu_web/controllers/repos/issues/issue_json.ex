defmodule JutsuWeb.IssueJSON do
  alias Jutsu.Repos.Issue

  @doc """
  Renders a list of issues.
  """
  def index(%{issues: issues}) do
    %{data: for(issue <- issues, do: data(issue))}
  end

  @doc """
  Renders a single issue.
  """
  def show(%{issue: issue}) do
    %{data: data(issue)}
  end

  defp data(%Issue{} = issue) do
    %{
      id: issue.id,
      title: issue.title,
      status: issue.status,
      closed_at: issue.closed_at
    }
  end
end
