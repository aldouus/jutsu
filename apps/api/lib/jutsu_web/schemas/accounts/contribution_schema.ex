defmodule JutsuWeb.Schemas.Accounts.ContributionSchema do
  use JSV.Schema

  defschema(%{
    type: :object,
    properties: %{
      contributions: %{
        type: :array,
        items: %{
          type: :object,
          properties: %{
            date: %{type: :string, format: :date},
            count: %{type: :integer}
          }
        }
      },
      total: %{type: :integer},
      start_date: %{type: :string, format: :date},
      end_date: %{type: :string, format: :date}
    }
  })
end
