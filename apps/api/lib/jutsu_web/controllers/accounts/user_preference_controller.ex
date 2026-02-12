defmodule JutsuWeb.UserPreferenceController do
  use JutsuWeb, :controller

  alias Jutsu.Accounts
  alias JutsuWeb.Schemas.Accounts.UserPreferenceSchema

  action_fallback JutsuWeb.FallbackController
  plug :authorize_preference when action in [:show, :update]

  defp authorize_preference(conn, _opts),
    do:
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :manage_preferences,
        policy: JutsuWeb.Policies.UserPreferencePolicy,
        load: :user_by_user_id_param
      )

  tags ["user_preferences"]

  operation :show,
    operation_id: "get_user_preferences",
    summary: "Get user preferences",
    security: [%{"bearer" => []}],
    parameters: [
      user_id: [in: :path, description: "User ID", schema: %{type: :string}, required: true]
    ],
    responses: [
      ok: [
        description: "User preferences",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: UserPreferenceSchema.json_schema()
              },
              required: [:data]
            }
          ]
        }
      ]
    ]

  def show(conn, %{"user_id" => user_id}) do
    with {:ok, preference} <- Accounts.get_user_preferences(user_id) do
      render(conn, :show, preference: preference)
    end
  end

  operation :update,
    operation_id: "update_user_preferences",
    summary: "Update user preferences",
    security: [%{"bearer" => []}],
    parameters: [
      user_id: [in: :path, description: "User ID", schema: %{type: :string}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              bottom_bar_display_mode: %{
                type: :string,
                enum: ["text_only", "text_and_icons", "icons_only"]
              }
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Updated preferences",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                data: UserPreferenceSchema.json_schema()
              },
              required: [:data]
            }
          ]
        }
      ]
    ]

  def update(conn, %{"user_id" => user_id} = params) do
    pref_params = params |> Map.get("preferences", params) |> Map.delete("user_id")

    with {:ok, preference} <- Accounts.update_user_preferences(user_id, pref_params) do
      render(conn, :show, preference: preference)
    end
  end
end
