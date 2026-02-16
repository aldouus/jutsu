defmodule JutsuWeb.TeamAvatarController do
  use JutsuWeb, :controller

  alias Jutsu.Accounts
  alias Jutsu.Avatars

  action_fallback JutsuWeb.FallbackController

  plug JutsuWeb.Plugs.RequireAdmin when action in [:upload, :delete]

  tags ["teams", "avatars"]

  operation :upload,
    operation_id: "upload_team_avatar",
    summary: "Upload team avatar",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "Team ID", schema: %{type: :string, format: :uuid}, required: true]
    ],
    request_body: [
      required: true,
      content: %{
        "multipart/form-data" => [
          schema: %{
            type: :object,
            properties: %{
              avatar: %{type: :string, format: :binary}
            },
            required: [:avatar]
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Avatar uploaded successfully",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                avatar_urls: %{
                  type: :object,
                  additionalProperties: %{type: :string, format: :uri}
                }
              }
            }
          ]
        }
      ],
      bad_request: [description: "Invalid file"],
      unauthorized: [description: "Unauthorized"]
    ]

  def upload(conn, %{"id" => id, "avatar" => upload}) do
    team = Accounts.get_team!(id)

    with {:ok, avatar_urls} <- Avatars.upload_avatar(:team, id, upload),
         {:ok, _updated_team} <-
           Accounts.update_team(team, %{avatar_uploaded_at: DateTime.utc_now() |> DateTime.truncate(:second)}) do
      conn
      |> put_status(:ok)
      |> json(%{avatar_urls: avatar_urls})
    end
  end

  operation :delete,
    operation_id: "delete_team_avatar",
    summary: "Delete team avatar",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "Team ID", schema: %{type: :string, format: :uuid}, required: true]
    ],
    responses: [
      no_content: [description: "Avatar deleted"],
      unauthorized: [description: "Unauthorized"]
    ]

  def delete(conn, %{"id" => id}) do
    team = Accounts.get_team!(id)

    with :ok <- Avatars.delete_avatar(:team, id),
         {:ok, _updated_team} <- Accounts.update_team(team, %{avatar_uploaded_at: nil}) do
      send_resp(conn, :no_content, "")
    end
  end
end
