defmodule JutsuWeb.PasskeyController do
  use JutsuWeb, :controller

  alias Jutsu.Accounts.Auth
  alias Jutsu.Accounts.WebAuthn
  alias JutsuWeb.Auth.Guardian

  tags ["auth"]

  operation :register_options,
    operation_id: "passkey_register_options",
    summary: "Get passkey registration options",
    security: [%{"bearer" => []}],
    responses: [
      ok: [
        description: "Registration options",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                challenge: %{type: :string},
                challenge_id: %{type: :string},
                rp: %{type: :object},
                user: %{type: :object},
                pubKeyCredParams: %{type: :array, items: %{type: :object}},
                timeout: %{type: :integer},
                attestation: %{type: :string},
                authenticatorSelection: %{type: :object},
                excludeCredentials: %{type: :array, items: %{type: :object}}
              }
            }
          ]
        }
      ]
    ]

  def register_options(conn, params) do
    user = Guardian.Plug.current_resource(conn)

    if user.totp_enabled and not Auth.step_up_verified?(user, params) do
      conn
      |> put_status(:forbidden)
      |> json(%{error: "step_up_required"})
    else
      case WebAuthn.generate_registration_challenge(user) do
        {:ok, options} ->
          json(conn, options)

        {:error, _reason} ->
          conn
          |> put_status(:internal_server_error)
          |> json(%{error: "Failed to generate challenge"})
      end
    end
  end

  operation :register_verify,
    operation_id: "passkey_register_verify",
    summary: "Verify passkey registration",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              challenge_id: %{type: :string},
              attestation_response: %{type: :object},
              name: %{type: :string}
            },
            required: [:challenge_id, :attestation_response]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Passkey registered",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                id: %{type: :string},
                name: %{type: :string},
                created_at: %{type: :string, format: :"date-time"}
              }
            }
          ]
        }
      ],
      bad_request: [
        description: "Verification failed",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{error: %{type: :string}}}
          ]
        }
      ]
    ]

  def register_verify(
        conn,
        %{"challenge_id" => challenge_id, "attestation_response" => attestation_response} = params
      ) do
    user = Guardian.Plug.current_resource(conn)

    if user.totp_enabled and not Auth.step_up_verified?(user, params) do
      conn
      |> put_status(:forbidden)
      |> json(%{error: "step_up_required"})
    else
      verify_passkey_registration(conn, user, challenge_id, attestation_response, params)
    end
  end

  defp verify_passkey_registration(conn, user, challenge_id, attestation_response, params) do
    case WebAuthn.verify_registration(user, attestation_response, challenge_id) do
      {:ok, passkey} ->
        name = Map.get(params, "name")
        if name, do: WebAuthn.update_passkey_name(passkey.id, user.id, name)

        conn
        |> put_status(:created)
        |> json(%{
          id: passkey.id,
          name: name || passkey.name,
          created_at: passkey.inserted_at
        })

      {:error, reason} ->
        require Logger
        Logger.error("Passkey verification failed: #{inspect(reason)}")
        conn |> put_status(:bad_request) |> json(%{error: "Passkey verification failed"})
    end
  end

  operation :authenticate_options,
    operation_id: "passkey_authenticate_options",
    summary: "Get passkey authentication options",
    request_body: [
      required: false,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{email: %{type: :string}}
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Authentication options",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                challenge: %{type: :string},
                challenge_id: %{type: :string},
                timeout: %{type: :integer},
                rpId: %{type: :string},
                userVerification: %{type: :string},
                allowCredentials: %{type: :array, items: %{type: :object}}
              }
            }
          ]
        }
      ]
    ]

  def authenticate_options(conn, params) do
    user_id =
      case Map.get(params, "email") do
        nil ->
          nil

        email ->
          case Jutsu.Accounts.get_user_by_email(email) do
            nil -> nil
            user -> user.id
          end
      end

    case WebAuthn.generate_authentication_challenge(user_id) do
      {:ok, options} ->
        json(conn, options)

      {:error, _reason} ->
        conn
        |> put_status(:internal_server_error)
        |> json(%{error: "Failed to generate challenge"})
    end
  end

  operation :authenticate_verify,
    operation_id: "passkey_authenticate_verify",
    summary: "Verify passkey authentication",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              challenge_id: %{type: :string},
              assertion_response: %{type: :object}
            },
            required: [:challenge_id, :assertion_response]
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Authenticated",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                access_token: %{type: :string},
                token_type: %{type: :string},
                expires_in: %{type: :integer},
                user_id: %{type: :string}
              }
            }
          ]
        }
      ],
      unauthorized: [
        description: "Authentication failed",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{error: %{type: :string}}}
          ]
        }
      ]
    ]

  def authenticate_verify(conn, %{
        "challenge_id" => challenge_id,
        "assertion_response" => assertion_response
      }) do
    case WebAuthn.verify_authentication(assertion_response, challenge_id) do
      {:ok, user} ->
        {:ok, _user, access_token, refresh_token} = Guardian.create_tokens(user)

        conn
        |> put_resp_cookie("refresh_token", refresh_token,
          http_only: true,
          secure: Application.get_env(:jutsu, :env) == :prod,
          same_site: "Lax",
          max_age: 7 * 24 * 60 * 60,
          path: "/"
        )
        |> json(%{
          access_token: access_token,
          refresh_token: refresh_token,
          token_type: "Bearer",
          expires_in: 900,
          user_id: user.id
        })

      {:error, _reason} ->
        conn |> put_status(:unauthorized) |> json(%{error: "Passkey authentication failed"})
    end
  end

  operation :index,
    operation_id: "list_passkeys",
    summary: "List user's passkeys",
    security: [%{"bearer" => []}],
    responses: [
      ok: [
        description: "List of passkeys",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                passkeys: %{
                  type: :array,
                  items: %{
                    type: :object,
                    properties: %{
                      id: %{type: :string},
                      name: %{type: :string, nullable: true},
                      created_at: %{type: :string, format: :"date-time"},
                      last_used_at: %{type: :string, format: :"date-time", nullable: true}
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
    passkeys = WebAuthn.list_passkeys(user.id)

    json(conn, %{
      passkeys:
        Enum.map(passkeys, fn pk ->
          %{
            id: pk.id,
            name: pk.name,
            created_at: pk.inserted_at,
            last_used_at: pk.last_used_at
          }
        end)
    })
  end

  operation :update,
    operation_id: "rename_passkey",
    summary: "Rename a passkey",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "Passkey ID", required: true, schema: %{type: :string}]
    ],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{name: %{type: :string}},
            required: [:name]
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Passkey renamed",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                id: %{type: :string},
                name: %{type: :string}
              }
            }
          ]
        }
      ],
      not_found: [
        description: "Passkey not found",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{error: %{type: :string}}}
          ]
        }
      ]
    ]

  def update(conn, %{"id" => id, "name" => name}) do
    user = Guardian.Plug.current_resource(conn)

    case WebAuthn.update_passkey_name(id, user.id, name) do
      {:ok, passkey} ->
        json(conn, %{id: passkey.id, name: passkey.name})

      {:error, :not_found} ->
        conn |> put_status(:not_found) |> json(%{error: "Passkey not found"})

      {:error, _} ->
        conn |> put_status(:unprocessable_entity) |> json(%{error: "Failed to rename passkey"})
    end
  end

  operation :delete,
    operation_id: "delete_passkey",
    summary: "Delete a passkey",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "Passkey ID", required: true, schema: %{type: :string}]
    ],
    responses: [
      ok: [
        description: "Passkey deleted",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{message: %{type: :string}}}
          ]
        }
      ],
      not_found: [
        description: "Passkey not found",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{error: %{type: :string}}}
          ]
        }
      ]
    ]

  def delete(conn, %{"id" => id}) do
    user = Guardian.Plug.current_resource(conn)

    case WebAuthn.delete_passkey(id, user.id) do
      {:ok, _} ->
        json(conn, %{message: "Passkey deleted"})

      {:error, :not_found} ->
        conn |> put_status(:not_found) |> json(%{error: "Passkey not found"})
    end
  end
end
