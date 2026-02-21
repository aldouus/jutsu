defmodule Jutsu.Repo.Migrations.AddIntIdToActionTasks do
  use Ecto.Migration

  def change do
    alter table(:action_tasks) do
      add :int_id, :bigint
    end

    create unique_index(:action_tasks, [:int_id])
  end
end
