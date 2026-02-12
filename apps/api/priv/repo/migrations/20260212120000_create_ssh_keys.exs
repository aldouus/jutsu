defmodule Jutsu.Repo.Migrations.CreateSSHKeys do
  use Ecto.Migration

  def change do
    create table(:ssh_keys, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, on_delete: :delete_all, type: :binary_id), null: false
      add :name, :string
      add :public_key_openssh, :text, null: false
      add :fingerprint_sha256, :string, null: false
      add :key_type, :string, null: false
      add :last_used_at, :utc_datetime

      timestamps(type: :utc_datetime)
    end

    create index(:ssh_keys, [:user_id])
    create unique_index(:ssh_keys, [:fingerprint_sha256])
    create unique_index(:ssh_keys, [:user_id, :name])
  end
end
