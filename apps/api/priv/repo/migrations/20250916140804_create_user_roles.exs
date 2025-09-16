defmodule Jutsu.Repo.Migrations.CreateUserRoles do
  use Ecto.Migration

  def change do
    create table(:user_roles, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :scope_type, :string
      add :scope_id, :uuid
      add :granted_at, :utc_datetime_usec
      add :user_id, references(:users, on_delete: :delete_all, type: :binary_id)
      add :role_id, references(:roles, on_delete: :delete_all, type: :binary_id)
      add :granted_by, references(:users, on_delete: :nilify_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    create index(:user_roles, [:user_id])
    create index(:user_roles, [:role_id])
    create index(:user_roles, [:granted_by])
    create unique_index(:user_roles, [:user_id, :role_id, :scope_type, :scope_id])
  end
end
