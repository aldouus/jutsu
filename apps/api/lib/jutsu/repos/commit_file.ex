defmodule Jutsu.Repos.CommitFile do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "commit_files" do
    field :commit_id, :binary_id
    field :file_id, :binary_id
    field :blob_id, :binary_id
    field :old_blob_id, :binary_id
    field :change_type, :string, default: "modified"
    field :lines_added, :integer, default: 0
    field :lines_deleted, :integer, default: 0

    belongs_to :file, Jutsu.Repos.File, define_field: false
    belongs_to :blob, Jutsu.Repos.Blob, define_field: false
    belongs_to :old_blob, Jutsu.Repos.Blob, define_field: false
    belongs_to :commit, Jutsu.Repos.Commit, define_field: false

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(commit_file, attrs) do
    commit_file
    |> cast(attrs, [:commit_id, :file_id, :blob_id, :old_blob_id, :change_type, :lines_added, :lines_deleted])
    |> validate_required([:commit_id, :file_id])
    |> validate_inclusion(:change_type, ["added", "modified", "deleted", "renamed"])
  end
end
