defmodule JutsuWeb.ReactionJSON do
  alias Jutsu.Repos.Reaction

  @doc """
  Renders a list of reactions.
  """
  def index(%{reactions: reactions}) do
    %{data: for(reaction <- reactions, do: data(reaction))}
  end

  @doc """
  Renders a single reaction.
  """
  def show(%{reaction: reaction}) do
    data(reaction)
  end

  @doc """
  Renders the toggle result.
  """
  def toggle(%{action: action, reaction: reaction}) do
    %{
      action: Atom.to_string(action),
      reaction: data(reaction)
    }
  end

  defp data(%Reaction{} = reaction) do
    base = %{
      id: reaction.id,
      emoji: reaction.emoji,
      user_id: reaction.user_id,
      review_comment_id: reaction.review_comment_id,
      inserted_at: reaction.inserted_at
    }

    case reaction.user do
      %Ecto.Association.NotLoaded{} ->
        base

      user when is_map(user) ->
        Map.put(base, :user, %{
          id: user.id,
          username: user.username
        })

      _ ->
        base
    end
  end
end
