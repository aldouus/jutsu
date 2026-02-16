defmodule Jutsu.Repo.Migrations.UpdateUsersAddNamesDropRole do
  use Ecto.Migration

  def change do
    alter table(:users) do
      add :first_name, :string
      add :last_name, :string
      remove :role
    end
  end
end
