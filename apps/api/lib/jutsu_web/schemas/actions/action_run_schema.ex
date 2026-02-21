defmodule JutsuWeb.Schemas.Actions.ActionRunSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      repository_id: %{type: :string, format: :uuid},
      workflow_id: %{type: :string},
      run_number: %{type: :integer},
      title: %{type: :string, nullable: true},
      status: %{type: :string, enum: ["queued", "in_progress", "success", "failure", "cancelled"]},
      event: %{type: :string},
      ref: %{type: :string, nullable: true},
      sha: %{type: :string, nullable: true},
      trigger_actor_id: %{type: :string, format: :uuid, nullable: true},
      started_at: %{type: :string, format: :"date-time", nullable: true},
      completed_at: %{type: :string, format: :"date-time", nullable: true},
      inserted_at: %{type: :string, format: :"date-time"},
      tasks: %{
        type: :array,
        items: %{
          type: :object,
          properties: %{
            id: %{type: :string, format: :uuid},
            job_id: %{type: :string},
            name: %{type: :string},
            status: %{type: :string},
            runner_id: %{type: :string, format: :uuid, nullable: true},
            labels: %{type: :array, items: %{type: :string}},
            needs: %{type: :array, items: %{type: :string}},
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
