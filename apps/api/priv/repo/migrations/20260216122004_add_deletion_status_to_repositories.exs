defmodule Jutsu.Repo.Migrations.AddDeletionStatusToRepositories do
  use Ecto.Migration

  def change do
    alter table(:repositories) do
      add :deletion_status, :string
    end

    create index(:repositories, [:deletion_status],
      where: "deletion_status IS NOT NULL",
      name: :repositories_deletion_status_partial_index
    )
  end
end
