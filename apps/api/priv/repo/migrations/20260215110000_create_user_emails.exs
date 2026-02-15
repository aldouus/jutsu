defmodule Jutsu.Repo.Migrations.CreateUserEmails do
  use Ecto.Migration

  def change do
    create table(:user_emails, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :user_id, references(:users, on_delete: :delete_all, type: :binary_id), null: false
      add :email, :string, null: false
      add :verified, :boolean, default: false, null: false
      add :verification_token, :string
      add :verification_sent_at, :utc_datetime
      add :is_primary, :boolean, default: false, null: false

      timestamps(type: :utc_datetime)
    end

    create index(:user_emails, [:user_id])
    create unique_index(:user_emails, [:email])
    create index(:user_emails, [:verification_token])
  end
end
