defmodule Jutsu.Repo.Migrations.AddAuthFeaturesToUsers do
  use Ecto.Migration

  def change do
    alter table(:users) do
      # Email verification
      add :email_verified, :boolean, default: false, null: false
      add :email_verification_token, :string
      add :email_verification_sent_at, :utc_datetime

      # Password reset
      add :password_reset_token, :string
      add :password_reset_sent_at, :utc_datetime

      # Two-Factor Authentication (TOTP)
      add :totp_secret, :string
      add :totp_enabled, :boolean, default: false, null: false
      add :totp_backup_codes, {:array, :string}
    end

    create index(:users, [:email_verification_token])
    create index(:users, [:password_reset_token])
  end
end
