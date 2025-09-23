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

  operation(:register,
    summary: "User registration",
    request_body:
      Operation.request_body("Registration", "application/json", %Schema{
        type: :object,
        properties: %{
          first_name: %Schema{type: :string},
          last_name: %Schema{type: :string},
          username: %Schema{type: :string},
          email: %Schema{type: :string},
          password: %Schema{type: :string}
        },
        required: [:first_name, :last_name, :username, :email, :password]
      }),
    responses: %{
      201 => Operation.response("Created", "application/json", %Schema{type: :object}),
      422 =>
        Operation.response("Unprocessable Entity", "application/json", %Schema{type: :object})
    }
  )

  def register(conn, params) do
    attrs = Map.get(params, "user", params)

    case Jutsu.Accounts.create_user(attrs) do
      {:ok, user} ->
        {:ok, token, _claims} = Guardian.encode_and_sign(user)

        conn
        |> put_status(:created)
        |> json(%{token: token, user_id: user.id})

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> put_view(json: JutsuWeb.ChangesetJSON)
        |> render(:error, changeset: changeset)
    end
  end
end
