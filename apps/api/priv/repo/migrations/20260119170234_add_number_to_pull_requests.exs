defmodule Jutsu.Repo.Migrations.AddNumberToPullRequests do
  use Ecto.Migration

  def change do
    alter table(:pull_requests) do
      add :number, :integer
    end

    create unique_index(:pull_requests, [:repository_id, :number])

    # Backfill existing PRs with sequential numbers per repository
    execute(
      """
      WITH numbered_prs AS (
        SELECT id, repository_id,
               ROW_NUMBER() OVER (PARTITION BY repository_id ORDER BY inserted_at, id) AS num
        FROM pull_requests
      )
      UPDATE pull_requests
      SET number = numbered_prs.num
      FROM numbered_prs
      WHERE pull_requests.id = numbered_prs.id
      """,
      ""
    )
  end
end
