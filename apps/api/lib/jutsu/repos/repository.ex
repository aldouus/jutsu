defmodule Jutsu.Repos.Repository do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "repositories" do
    field :name, :string
    field :description, :string
    field :url, :string
    field :visibility, Ecto.Enum, values: [:public, :private]
    field :owner_user_id, :binary_id
    field :owner_team_id, :binary_id
    field :default_bookmark_id, :binary_id
    field :stars_count, :integer, default: 0
    field :imported_from_url, :string
    field :import_status, :string
    field :deletion_status, :string

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(repository, attrs) do
    repository
    |> cast(attrs, [
      :name,
      :description,
      :url,
      :visibility,
      :owner_user_id,
      :owner_team_id,
      :imported_from_url,
      :import_status,
      :deletion_status
    ])
    |> validate_required([:name, :visibility, :url])
    |> validate_repo_identity()
    |> check_constraint(:visibility,
      name: :repositories_visibility_check,
      message: "must be public or private"
    )
    |> unique_constraint(:url, name: :repositories_url_index)
    |> unique_constraint([:owner_user_id, :name],
      name: :repositories_owner_user_id_name_index,
      error_key: :name
    )
    |> unique_constraint([:owner_team_id, :name],
      name: :repositories_owner_team_id_name_index,
      error_key: :name
    )
    |> check_constraint(:owner_user_id, name: :repositories_owner_xor_check)
  end

  defp validate_repo_identity(changeset) do
    changeset
    |> validate_change(:url, fn :url, url ->
      case Jutsu.Git.Storage.validate_repo_url(url) do
        :ok -> []
        {:error, _} -> [url: "must be owner/name without path traversal"]
      end
    end)
    |> validate_change(:name, fn :name, name ->
      if Jutsu.Git.Storage.valid_repo_name?(name) do
        []
      else
        [name: "is invalid"]
      end
    end)
  end
end
