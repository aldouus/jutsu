defmodule Jutsu.Repos.RepositoryCollaborator do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "repository_collaborators" do
    field :subject_type, :string
    field :subject_id, Ecto.UUID
    field :granted_at, :utc_datetime_usec
    field :repository_id, :binary_id
    field :role_id, :binary_id
    field :granted_by, :binary_id

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(repository_collaborator, attrs) do
    repository_collaborator
    |> cast(attrs, [
      :subject_type,
      :subject_id,
      :granted_at,
      :repository_id,
      :role_id,
      :granted_by
    ])
    |> validate_required([:subject_type, :subject_id, :granted_at, :repository_id, :role_id])
    |> validate_inclusion(:subject_type, ["user"])
  end

  def update_changeset(repository_collaborator, attrs) do
    repository_collaborator
    |> cast(attrs, [:granted_at, :granted_by])
    |> validate_required([:granted_at])
  end
end
