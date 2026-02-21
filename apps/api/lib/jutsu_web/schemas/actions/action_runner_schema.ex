defmodule JutsuWeb.Schemas.Actions.ActionRunnerSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      id: %{type: :string, format: :uuid},
      uuid: %{type: :string},
      name: %{type: :string},
      labels: %{type: :array, items: %{type: :string}},
      version: %{type: :string, nullable: true},
      status: %{type: :string, enum: ["offline", "idle", "active"]},
      last_online_at: %{type: :string, format: :"date-time", nullable: true},
      ephemeral: %{type: :boolean},
      owner_type: %{type: :string},
      owner_id: %{type: :string, format: :uuid, nullable: true},
      inserted_at: %{type: :string, format: :"date-time"}
    }
  })
end
