defmodule JutsuWeb.ReviewCommentJSON do
  alias Jutsu.Repos.ReviewComment
  alias JutsuWeb.Helpers.ViewerPermissions

  @doc """
  Renders a list of review_comments with pagination.
  """
  def index(%{review_comments: review_comments, next_cursor: next_cursor, current_user: current_user, repository: repo}) do
    %{
      entries: for(review_comment <- review_comments, do: data(review_comment, current_user, repo)),
      next_cursor: next_cursor
    }
  end

  def index(%{review_comments: review_comments, next_cursor: next_cursor}) do
    %{
      entries: for(review_comment <- review_comments, do: data(review_comment, nil, nil)),
      next_cursor: next_cursor
    }
  end

  @doc """
  Renders a single review_comment.
  """
  def show(%{review_comment: review_comment, current_user: current_user, repository: repo}) do
    %{data: data(review_comment, current_user, repo)}
  end

  def show(%{review_comment: review_comment, current_user: current_user}) do
    %{data: data(review_comment, current_user, nil)}
  end

  def show(%{review_comment: review_comment}) do
    %{data: data(review_comment, nil, nil)}
  end

  defp data(%ReviewComment{} = review_comment, current_user, repo) do
    base = %{
      id: review_comment.id,
      body: review_comment.body,
      file_path: review_comment.file_path,
      line_number: review_comment.line_number,
      commit_sha: review_comment.commit_sha,
      change_id: review_comment.change_id,
      pull_request_id: review_comment.pull_request_id,
      review_id: review_comment.review_id,
      author_id: review_comment.author_id,
      inserted_at: review_comment.inserted_at,
      updated_at: review_comment.updated_at
    }

    viewer_permissions = ViewerPermissions.for_review_comment(current_user, review_comment, repo)
    Map.put(base, :viewer_permissions, viewer_permissions)
  end
end
