defmodule Jutsu.Repos.Commit do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "commits" do
    field :message, :string
    field :sha, :string
    field :change_id, :string
    field :committed_at, :utc_datetime_usec
    field :repository_id, :binary_id
    field :author_name, :string
    field :author_email, :string

    belongs_to :author, Jutsu.Accounts.User
    belongs_to :pushed_by, Jutsu.Accounts.User

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(commit, attrs) do
    commit
    |> cast(attrs, [
      :sha,
      :change_id,
      :message,
      :committed_at,
      :repository_id,
      :author_id,
      :author_name,
      :author_email,
      :pushed_by_id
    ])
    |> validate_required([:sha, :message, :committed_at, :repository_id])
    |> unique_constraint(:sha)
    |> unique_constraint(:change_id)
  end

  def update_changeset(commit, attrs) do
    commit
    |> cast(attrs, [
      :sha,
      :change_id,
      :message,
      :committed_at,
      :author_id,
      :author_name,
      :author_email,
      :pushed_by_id
    ])
    |> validate_required([:sha, :message, :committed_at])
    |> unique_constraint(:sha)
    |> unique_constraint(:change_id)
  end
end
