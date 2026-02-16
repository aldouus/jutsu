defmodule JutsuWeb.UserEmailController do
  use JutsuWeb, :controller

  alias Jutsu.Accounts
  alias JutsuWeb.Auth.Guardian

  tags ["auth"]

  operation :index,
    operation_id: "list_user_emails",
    summary: "List user's email addresses",
    security: [%{"bearer" => []}],
    responses: [
      ok: [
        description: "List of email addresses",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                emails: %{
                  type: :array,
                  items: %{
                    type: :object,
                    properties: %{
                      id: %{type: :string},
                      email: %{type: :string},
                      verified: %{type: :boolean},
                      is_primary: %{type: :boolean},
                      created_at: %{type: :string, format: :"date-time"}
                    }
                  }
                }
              }
            }
          ]
        }
      ]
    ]

  def index(conn, _params) do
    user = Guardian.Plug.current_resource(conn)
    emails = Accounts.list_emails_for_user(user.id)

    json(conn, %{
      emails:
        Enum.map(emails, fn e ->
          %{
            id: e.id,
            email: e.email,
            verified: e.verified,
            is_primary: e.is_primary,
            created_at: e.inserted_at
          }
        end)
    })
  end

  operation :create,
    operation_id: "add_user_email",
    summary: "Add an email address",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{email: %{type: :string}},
            required: [:email]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Email added",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                id: %{type: :string},
                email: %{type: :string},
                verified: %{type: :boolean},
                is_primary: %{type: :boolean},
                created_at: %{type: :string, format: :"date-time"}
              }
            }
          ]
        }
      ],
      unprocessable_entity: [
        description: "Validation failed",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{errors: %{type: :object}}}
          ]
        }
      ]
    ]

  def create(conn, %{"email" => email}) do
    user = Guardian.Plug.current_resource(conn)

    case Accounts.create_user_email(%{user_id: user.id, email: email}) do
      {:ok, user_email} ->
        Jutsu.Emails.AuthEmail.email_addition_verification(user_email.email, user_email.verification_token)
        |> Jutsu.Mailer.deliver()

        conn
        |> put_status(:created)
        |> json(%{
          id: user_email.id,
          email: user_email.email,
          verified: user_email.verified,
          is_primary: user_email.is_primary,
          created_at: user_email.inserted_at
        })

      {:error, changeset} ->
        errors =
          Ecto.Changeset.traverse_errors(changeset, fn {msg, opts} ->
            Regex.replace(~r"%{(\w+)}", msg, fn _, key ->
              opts |> Keyword.get(String.to_existing_atom(key), key) |> to_string()
            end)
          end)

        conn
        |> put_status(:unprocessable_entity)
        |> json(%{errors: errors})
    end
  end

  operation :delete,
    operation_id: "delete_user_email",
    summary: "Delete an email address",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "Email ID", required: true, schema: %{type: :string}]
    ],
    responses: [
      ok: [
        description: "Email deleted",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{message: %{type: :string}}}
          ]
        }
      ],
      not_found: [
        description: "Email not found",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{error: %{type: :string}}}
          ]
        }
      ],
      unprocessable_entity: [
        description: "Cannot delete primary email",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{error: %{type: :string}}}
          ]
        }
      ]
    ]

  def delete(conn, %{"id" => id}) do
    user = Guardian.Plug.current_resource(conn)

    case Accounts.get_user_email_for_user(id, user.id) do
      nil ->
        conn |> put_status(:not_found) |> json(%{error: "Email not found"})

      email ->
        case Accounts.delete_user_email(email) do
          {:ok, _} ->
            json(conn, %{message: "Email deleted"})

          {:error, :cannot_delete_primary} ->
            conn
            |> put_status(:unprocessable_entity)
            |> json(%{error: "Cannot delete primary email address"})
        end
    end
  end

  operation :verify,
    operation_id: "verify_user_email",
    summary: "Verify an email address via token",
    parameters: [
      token: [in: :path, description: "Verification token", required: true, schema: %{type: :string}]
    ],
    responses: [
      ok: [
        description: "Email verified",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{message: %{type: :string}}}
          ]
        }
      ],
      not_found: [
        description: "Invalid token",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{error: %{type: :string}}}
          ]
        }
      ]
    ]

  def verify(conn, %{"token" => token}) do
    case Accounts.get_user_email_by_verification_token(token) do
      nil ->
        conn |> put_status(:not_found) |> json(%{error: "Invalid or expired verification token"})

      email ->
        case Accounts.verify_user_email(email) do
          {:ok, _} -> json(conn, %{message: "Email verified successfully"})
          {:error, _} -> conn |> put_status(:unprocessable_entity) |> json(%{error: "Verification failed"})
        end
    end
  end

  operation :resend_verification,
    operation_id: "resend_email_verification",
    summary: "Resend verification email",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "Email ID", required: true, schema: %{type: :string}]
    ],
    responses: [
      ok: [
        description: "Verification email sent",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{message: %{type: :string}}}
          ]
        }
      ],
      not_found: [
        description: "Email not found",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{error: %{type: :string}}}
          ]
        }
      ]
    ]

  def resend_verification(conn, %{"id" => id}) do
    user = Guardian.Plug.current_resource(conn)

    case Accounts.get_user_email_for_user(id, user.id) do
      nil ->
        conn |> put_status(:not_found) |> json(%{error: "Email not found"})

      %{verified: true} ->
        conn |> put_status(:unprocessable_entity) |> json(%{error: "Email already verified"})

      email ->
        token = :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)

        email
        |> Ecto.Changeset.change(
          verification_token: token,
          verification_sent_at: DateTime.truncate(DateTime.utc_now(), :second)
        )
        |> Jutsu.Repo.update!()

        Jutsu.Emails.AuthEmail.email_addition_verification(email.email, token)
        |> Jutsu.Mailer.deliver()

        json(conn, %{message: "Verification email sent"})
    end
  end

  operation :set_primary,
    operation_id: "set_primary_email",
    summary: "Set an email as primary",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "Email ID", required: true, schema: %{type: :string}]
    ],
    responses: [
      ok: [
        description: "Primary email updated",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{message: %{type: :string}}}
          ]
        }
      ],
      not_found: [
        description: "Email not found",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{error: %{type: :string}}}
          ]
        }
      ],
      unprocessable_entity: [
        description: "Email not verified",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{error: %{type: :string}}}
          ]
        }
      ]
    ]

  def set_primary(conn, %{"id" => id}) do
    user = Guardian.Plug.current_resource(conn)

    case Accounts.set_primary_email(user.id, id) do
      {:ok, _} ->
        json(conn, %{message: "Primary email updated"})

      {:error, :email, :not_found, _} ->
        conn |> put_status(:not_found) |> json(%{error: "Email not found"})

      {:error, :email, :not_verified, _} ->
        conn |> put_status(:unprocessable_entity) |> json(%{error: "Email must be verified before setting as primary"})

      {:error, _, _, _} ->
        conn |> put_status(:unprocessable_entity) |> json(%{error: "Failed to update primary email"})
    end
  end
end
