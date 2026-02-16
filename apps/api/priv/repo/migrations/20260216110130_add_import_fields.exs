defmodule Jutsu.Repo.Migrations.AddImportFields do
  use Ecto.Migration

  def change do
    alter table(:repositories) do
      add :imported_from_url, :string
      add :import_status, :string
    end

    alter table(:issues) do
      add :external_author_name, :string
      add :number, :integer
    end

    create unique_index(:issues, [:repository_id, :number],
      where: "number IS NOT NULL",
      name: :issues_repository_id_number_index
    )

    alter table(:pull_requests) do
      add :external_author_name, :string
      add :source_branch_name, :string
      add :target_branch_name, :string
    end
  end
end
