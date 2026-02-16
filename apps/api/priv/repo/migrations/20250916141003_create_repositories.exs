defmodule Jutsu.Repo.Migrations.CreateRepositories do
  use Ecto.Migration

  def change do
    create table(:repositories, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string
      add :description, :text
      add :url, :string
      add :visibility, :string
      add :owner_user_id, references(:users, on_delete: :nilify_all, type: :binary_id)
      add :owner_team_id, references(:teams, on_delete: :nilify_all, type: :binary_id)

      timestamps(type: :utc_datetime)
    end

    # Unique name per owner (partial uniques)
    create unique_index(:repositories, [:owner_user_id, :name],
             where: "owner_user_id IS NOT NULL",
             name: :repositories_owner_user_id_name_index
           )

    create unique_index(:repositories, [:owner_team_id, :name],
             where: "owner_team_id IS NOT NULL",
             name: :repositories_owner_team_id_name_index
           )

    create unique_index(:repositories, [:url], name: :repositories_url_index)

    create index(:repositories, [:owner_user_id])
    create index(:repositories, [:owner_team_id])

    create constraint(:repositories, :repositories_visibility_check,
             check: "visibility in ('public','private')"
           )

    # Exactly one owner must be set (XOR)
    execute("""
    ALTER TABLE repositories
    ADD CONSTRAINT repositories_owner_xor_check
    CHECK (
      (owner_user_id IS NOT NULL) <> (owner_team_id IS NOT NULL)
    )
    """)
  end
end
