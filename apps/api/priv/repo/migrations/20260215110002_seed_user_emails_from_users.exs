defmodule Jutsu.Repo.Migrations.SeedUserEmailsFromUsers do
  use Ecto.Migration

  def up do
    execute """
    INSERT INTO user_emails (id, user_id, email, verified, is_primary, inserted_at, updated_at)
    SELECT
      gen_random_uuid(),
      id,
      LOWER(email),
      COALESCE(email_verified, false),
      true,
      NOW(),
      NOW()
    FROM users
    WHERE email IS NOT NULL
    ON CONFLICT (email) DO NOTHING
    """
  end

  def down do
    execute "DELETE FROM user_emails WHERE is_primary = true"
  end
end
