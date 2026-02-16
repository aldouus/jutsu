defmodule JutsuWeb.ContributionController do
  use JutsuWeb, :controller

  alias Jutsu.Accounts
  alias Jutsu.Repos
  alias JutsuWeb.Schemas.Accounts.ContributionSchema

  action_fallback JutsuWeb.FallbackController

  tags ["contributions"]

  operation :show,
    operation_id: "get_user_contributions",
    summary: "Get user contribution graph data",
    parameters: [
      username: [
        in: :path,
        description: "Username",
        schema: %{type: :string},
        required: true
      ]
    ],
    responses: [
      ok: [
        description: "Contribution data",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: ContributionSchema.json_schema()
              },
              required: [:data]
            }
          ]
        }
      ],
      not_found: [
        description: "User not found"
      ]
    ]

  def show(conn, %{"username" => username}) do
    case Accounts.get_user_by_username(username) do
      nil ->
        {:error, :not_found}

      user ->
        viewer = conn.assigns[:current_user]
        include_private = should_include_private?(user, viewer)
        contributions = Repos.get_user_contributions(user.id, %{include_private: include_private})
        render(conn, :show, contributions: contributions)
    end
  end

  defp should_include_private?(user, viewer) do
    if viewer && viewer.id == user.id do
      case Accounts.get_user_preferences(user.id) do
        {:ok, prefs} -> prefs.show_private_contributions
        _ -> false
      end
    else
      false
    end
  end
end
