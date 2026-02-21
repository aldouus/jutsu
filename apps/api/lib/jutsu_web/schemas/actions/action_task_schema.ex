defmodule JutsuWeb.Schemas.Actions.ActionTaskSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      run_id: %{type: :string, format: :uuid},
      job_id: %{type: :string},
      name: %{type: :string},
      status: %{type: :string, enum: ["queued", "in_progress", "success", "failure", "cancelled", "skipped"]},
      runner_id: %{type: :string, format: :uuid, nullable: true},
      labels: %{type: :array, items: %{type: :string}},
      needs: %{type: :array, items: %{type: :string}},
      log_length: %{type: :integer},
      started_at: %{type: :string, format: :"date-time", nullable: true},
      completed_at: %{type: :string, format: :"date-time", nullable: true},
      inserted_at: %{type: :string, format: :"date-time"},
      steps: %{
        type: :array,
        items: %{
          type: :object,
          properties: %{
            id: %{type: :string, format: :uuid},
            step_number: %{type: :integer},
            name: %{type: :string},
            status: %{type: :string},
            log_index: %{type: :integer},
            log_length: %{type: :integer},
            started_at: %{type: :string, format: :"date-time", nullable: true},
            completed_at: %{type: :string, format: :"date-time", nullable: true}
          }
        },
        nullable: true
      }
    }
  })
end
