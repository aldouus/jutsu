defmodule JutsuWeb.SSHKeyController do
  use JutsuWeb, :controller

  alias Jutsu.Accounts
  alias JutsuWeb.Auth.Guardian

  tags ["auth"]

  operation :index,
    operation_id: "list_ssh_keys",
    summary: "List user's SSH keys",
    security: [%{"bearer" => []}],
    responses: [
      ok: [
        description: "List of SSH keys",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                ssh_keys: %{
                  type: :array,
                  items: %{
                    type: :object,
                    properties: %{
                      id: %{type: :string},
                      name: %{type: :string, nullable: true},
                      fingerprint_sha256: %{type: :string},
                      key_type: %{type: :string},
                      last_used_at: %{type: :string, format: :"date-time", nullable: true},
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
    ssh_keys = Accounts.list_ssh_keys_for_user(user.id)

    json(conn, %{
      ssh_keys:
        Enum.map(ssh_keys, fn key ->
          %{
            id: key.id,
            name: key.name,
            fingerprint_sha256: key.fingerprint_sha256,
            key_type: key.key_type,
            last_used_at: key.last_used_at,
            created_at: key.inserted_at
          }
        end)
    })
  end

  operation :create,
    operation_id: "create_ssh_key",
    summary: "Add an SSH key",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              name: %{type: :string},
              public_key: %{type: :string}
            },
            required: [:public_key]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "SSH key created",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                id: %{type: :string},
                name: %{type: :string, nullable: true},
                fingerprint_sha256: %{type: :string},
                key_type: %{type: :string},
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

  def create(conn, %{"public_key" => _public_key} = params) do
    user = Guardian.Plug.current_resource(conn)

    attrs = %{
      user_id: user.id,
      name: Map.get(params, "name"),
      public_key_openssh: params["public_key"]
    }

    case Accounts.create_ssh_key(attrs) do
      {:ok, key} ->
        conn
        |> put_status(:created)
        |> json(%{
          id: key.id,
          name: key.name,
          fingerprint_sha256: key.fingerprint_sha256,
          key_type: key.key_type,
          created_at: key.inserted_at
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
    operation_id: "delete_ssh_key",
    summary: "Delete an SSH key",
    security: [%{"bearer" => []}],
    parameters: [
      id: [in: :path, description: "SSH key ID", required: true, schema: %{type: :string}]
    ],
    responses: [
      ok: [
        description: "SSH key deleted",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{message: %{type: :string}}}
          ]
        }
      ],
      not_found: [
        description: "SSH key not found",
        content: %{
          "application/json" => [
            schema: %{type: :object, properties: %{error: %{type: :string}}}
          ]
        }
      ]
    ]

  def delete(conn, %{"id" => id}) do
    user = Guardian.Plug.current_resource(conn)

    case Accounts.delete_ssh_key_for_user(id, user.id) do
      {:ok, _} -> json(conn, %{message: "SSH key deleted"})
      {:error, :not_found} -> conn |> put_status(:not_found) |> json(%{error: "SSH key not found"})
    end
  end
end
