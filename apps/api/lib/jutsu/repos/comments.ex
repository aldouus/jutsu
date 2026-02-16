defmodule Jutsu.Repos.Comments do
  @moduledoc """
  Context for managing comments on issues and pull requests.
  """

  import Ecto.Query, warn: false
  alias Jutsu.Repo
  alias Jutsu.Repos.Comment

  def list_by_issue(issue_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from c in Comment,
        where: c.issue_id == ^issue_id,
        order_by: [asc: c.inserted_at, asc: c.id],
        limit: ^(limit + 1)

    q = apply_cursor(base, cursor)
    entries = Repo.all(q)
    return_page(entries, limit)
  end

  def list_by_pull_request(pull_request_id, opts \\ %{}) do
    import Jutsu.Pagination
    limit = cap_limit(Map.get(opts, "limit"))
    cursor = decode_cursor(Map.get(opts, "cursor"))

    base =
      from c in Comment,
        where: c.pull_request_id == ^pull_request_id,
        order_by: [asc: c.inserted_at, asc: c.id],
        limit: ^(limit + 1)

    q = apply_cursor(base, cursor)
    entries = Repo.all(q)
    return_page(entries, limit)
  end

  def get!(id), do: Repo.get!(Comment, id)

  def create(attrs \\ %{}) do
    %Comment{}
    |> Comment.changeset(attrs)
    |> Repo.insert()
  end

  def update(%Comment{} = comment, attrs) do
    comment
    |> Comment.changeset(attrs)
    |> Repo.update()
  end

  def delete(%Comment{} = comment) do
    Repo.delete(comment)
  end

  defp apply_cursor(query, %{"inserted_at" => iat, "id" => id}) do
    {:ok, dt, _} = DateTime.from_iso8601(iat)
    from c in query, where: c.inserted_at > ^dt or (c.inserted_at == ^dt and c.id > ^id)
  end

  defp apply_cursor(query, _), do: query

  defp return_page(entries, limit) do
    if length(entries) > limit do
      trimmed = Enum.take(entries, limit)
      last = List.last(trimmed)

      %{
        entries: trimmed,
        next_cursor:
          Jutsu.Pagination.encode_cursor(%{
            "inserted_at" => DateTime.to_iso8601(last.inserted_at),
            "id" => last.id
          })
      }
    else
      %{entries: entries, next_cursor: nil}
    end
  end
end
