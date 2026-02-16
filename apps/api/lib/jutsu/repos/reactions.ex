defmodule Jutsu.Repos.Reactions do
  @moduledoc """
  Context for managing reactions on review comments.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo
  alias Jutsu.Repos.Reaction

  @doc """
  Returns all reactions for a review comment.
  """
  def list_by_review_comment(review_comment_id) do
    from(r in Reaction,
      where: r.review_comment_id == ^review_comment_id,
      preload: [:user],
      order_by: [asc: r.inserted_at]
    )
    |> Repo.all()
  end

  @doc """
  Returns reactions for multiple review comments, grouped by comment ID.
  """
  def list_by_review_comment_ids(comment_ids) when is_list(comment_ids) do
    from(r in Reaction,
      where: r.review_comment_id in ^comment_ids,
      preload: [:user],
      order_by: [asc: r.inserted_at]
    )
    |> Repo.all()
    |> Enum.group_by(& &1.review_comment_id)
  end

  @doc """
  Gets a single reaction by ID.
  """
  def get(id) do
    Repo.get(Reaction, id)
  end

  @doc """
  Gets a reaction by user, comment, and emoji.
  """
  def get_by_user_comment_emoji(user_id, review_comment_id, emoji) do
    from(r in Reaction,
      where: r.user_id == ^user_id and r.review_comment_id == ^review_comment_id and r.emoji == ^emoji
    )
    |> Repo.one()
  end

  @doc """
  Creates a reaction.
  """
  def create(attrs) do
    %Reaction{}
    |> Reaction.changeset(attrs)
    |> Repo.insert()
  end

  @doc """
  Deletes a reaction.
  """
  def delete(%Reaction{} = reaction) do
    Repo.delete(reaction)
  end

  @doc """
  Toggles a reaction (creates if not exists, deletes if exists).
  Returns {:created, reaction} or {:deleted, reaction}.
  """
  def toggle(user_id, review_comment_id, emoji) do
    case get_by_user_comment_emoji(user_id, review_comment_id, emoji) do
      nil ->
        case create(%{user_id: user_id, review_comment_id: review_comment_id, emoji: emoji}) do
          {:ok, reaction} -> {:ok, {:created, reaction}}
          {:error, changeset} -> {:error, changeset}
        end

      reaction ->
        case delete(reaction) do
          {:ok, reaction} -> {:ok, {:deleted, reaction}}
          {:error, changeset} -> {:error, changeset}
        end
    end
  end
end
