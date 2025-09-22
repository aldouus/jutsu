defmodule JutsuWeb.AuthController do
  use JutsuWeb, :controller
  use OpenApiSpex.ControllerSpecs

  alias OpenApiSpex.{Operation, Schema}

  alias JutsuWeb.Auth.Guardian

  tags(["auth"])

  operation(:login,
    summary: "User login",
    request_body:
      Operation.request_body("Credentials", "application/json", %Schema{
        type: :object,
        properties: %{email: %Schema{type: :string}, password: %Schema{type: :string}},
        required: [:email, :password]
      }),
    responses: %{
      200 =>
        Operation.response("Authenticated", "application/json", %Schema{
          type: :object,
          properties: %{token: %Schema{type: :string}, user_id: %Schema{type: :string}}
        }),
      401 =>
        Operation.response("Unauthorized", "application/json", %Schema{
          type: :object,
          properties: %{error: %Schema{type: :string}}
        })
    }
  )

  def login(conn, %{"email" => email, "password" => password}) do
    case Guardian.authenticate(email, password) do
      {:ok, user, token} -> json(conn, %{token: token, user_id: user.id})
      {:error, _} -> conn |> put_status(:unauthorized) |> json(%{error: "invalid_credentials"})
    end
  end
end
