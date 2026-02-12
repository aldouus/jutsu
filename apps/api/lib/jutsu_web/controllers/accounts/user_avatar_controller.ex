defmodule JutsuWeb.UserAvatarController do
  use Phoenix.Controller, formats: [:json]
  use Oaskit.Controller
  use Gettext, backend: JutsuWeb.Gettext

  import Plug.Conn
  use Phoenix.VerifiedRoutes,
    endpoint: JutsuWeb.Endpoint,
    router: JutsuWeb.Router,
    statics: JutsuWeb.static_paths()

  alias Jutsu.Accounts
  alias Jutsu.Avatars

  action_fallback JutsuWeb.FallbackController

  plug :authorize_upload when action in [:upload]
  plug :authorize_delete when action in [:delete]

  defp authorize_upload(conn, _opts),
    do:
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :update_user,
        policy: JutsuWeb.Policies.UserPolicy,
        load: :user_by_id_param
      )

  defp authorize_delete(conn, _opts),
    do:
      JutsuWeb.Plugs.Authorize.call(conn,
        action: :update_user,
        policy: JutsuWeb.Policies.UserPolicy,
        load: :user_by_id_param
      )

  tags ["users", "avatars"]

  operation :upload,
    operation_id: "upload_user_avatar",
    summary: "Upload user avatar",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "User ID", schema: %{type: :string, format: :uuid}, required: true]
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
    user = Accounts.get_user!(id)

    with {:ok, avatar_urls} <- Avatars.upload_avatar(:user, id, upload),
         {:ok, _updated_user} <-
           Accounts.update_user_avatar(user, %{avatar_uploaded_at: DateTime.utc_now() |> DateTime.truncate(:second)}) do
      conn
      |> put_status(:ok)
      |> json(%{avatar_urls: avatar_urls})
    end
  end

  operation :delete,
    operation_id: "delete_user_avatar",
    summary: "Delete user avatar",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "User ID", schema: %{type: :string, format: :uuid}, required: true]
    ],
    responses: [
      no_content: [description: "Avatar deleted"],
      unauthorized: [description: "Unauthorized"]
    ]

  def delete(conn, %{"id" => id}) do
    user = Accounts.get_user!(id)

    with :ok <- Avatars.delete_avatar(:user, id),
         {:ok, _updated_user} <- Accounts.update_user_avatar(user, %{avatar_uploaded_at: nil}) do
      send_resp(conn, :no_content, "")
    end
  end
end
