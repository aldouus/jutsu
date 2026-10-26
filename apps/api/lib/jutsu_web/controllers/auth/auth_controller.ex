defmodule JutsuWeb.AuthController do
  use JutsuWeb, :controller

  alias Jutsu.Accounts
  alias Jutsu.Accounts.Auth
  alias Jutsu.Emails.AuthEmail
  alias JutsuWeb.Auth.Guardian

  tags ["auth"]

  operation :login,
    operation_id: "login_user",
    summary: "User login",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              email: %{type: :string},
              password: %{type: :string}
            },
            required: [:email, :password]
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
                user_id: %{type: :string},
                requires_2fa: %{type: :boolean},
                message: %{type: :string}
              }
            }
          ]
        }
      ],
      unauthorized: [
        description: "Unauthorized",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def login(conn, %{"email" => email, "password" => password}) do
    case Guardian.authenticate(email, password) do
      {:ok, user, access_token, refresh_token} ->
        if user.totp_enabled do
          case Auth.create_2fa_challenge(user.id) do
            {:ok, challenge_token} ->
              conn
              |> json(%{
                requires_2fa: true,
                challenge_token: challenge_token,
                message: "Two-factor authentication required. Use POST /api/auth/2fa/verify"
              })

            {:error, _} ->
              conn
              |> put_status(:service_unavailable)
              |> json(%{error: "unavailable"})
          end
        else
          conn
          |> put_refresh_token_cookie(refresh_token)
          |> json(%{
            access_token: access_token,
            refresh_token: refresh_token,
            token_type: "Bearer",
            expires_in: 900,
            user_id: user.id
          })
        end

      {:error, _} ->
        conn |> put_status(:unauthorized) |> json(%{error: "invalid_credentials"})
    end
  end

  operation :register,
    operation_id: "register_user",
    summary: "User registration",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              first_name: %{type: :string},
              last_name: %{type: :string},
              username: %{type: :string},
              email: %{type: :string},
              password: %{
                type: :string,
                minLength: 8,
                description: "Must score >= 2 on zxcvbn strength check"
              }
            },
            required: [:first_name, :last_name, :username, :email, :password]
          }
        ]
      }
    ],
    responses: [
      created: [
        description: "Created",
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
      unprocessable_entity: [
        description: "Unprocessable Entity",
        content: %{
          "application/json" => [schema: %{type: :object}]
        }
      ]
    ]

  def register(conn, params) do
    attrs = Map.get(params, "user", params)

    case Jutsu.Accounts.create_user(attrs) do
      {:ok, user} ->
        {:ok, _user, access_token, refresh_token} = Guardian.create_tokens(user)

        # Send email verification asynchronously
        Task.start(fn ->
          case Auth.generate_email_verification_token(user) do
            {:ok, _user, token} ->
              AuthEmail.email_verification(user, token) |> Jutsu.Mailer.deliver()

            _ ->
              :ok
          end
        end)

        conn
        |> put_status(:created)
        |> put_refresh_token_cookie(refresh_token)
        |> json(%{
          access_token: access_token,
          refresh_token: refresh_token,
          token_type: "Bearer",
          expires_in: 900,
          user_id: user.id
        })

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> put_view(json: JutsuWeb.ChangesetJSON)
        |> render(:error, changeset: changeset)
    end
  end

  operation :refresh,
    operation_id: "refresh_access_token",
    summary: "Refresh access token",
    request_body: [
      required: false,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{refresh_token: %{type: :string}}
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Token refreshed",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                access_token: %{type: :string},
                token_type: %{type: :string},
                expires_in: %{type: :integer}
              }
            }
          ]
        }
      ],
      unauthorized: [
        description: "Unauthorized",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def refresh(conn, params) do
    refresh_token =
      get_refresh_token_from_cookie(conn) || Map.get(params, "refresh_token")

    case refresh_token do
      nil ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "refresh_token_missing"})

      token ->
        case Guardian.refresh_tokens(token) do
          {:ok, new_access_token, new_refresh_token} ->
            conn
            |> put_refresh_token_cookie(new_refresh_token)
            |> json(%{
              access_token: new_access_token,
              refresh_token: new_refresh_token,
              token_type: "Bearer",
              expires_in: 900
            })

          {:error, _reason} ->
            conn
            |> delete_refresh_token_cookie()
            |> put_status(:unauthorized)
            |> json(%{error: "invalid_refresh_token"})
        end
    end
  end

  operation :logout,
    operation_id: "logout",
    summary: "Logout and revoke tokens",
    responses: [
      ok: [
        description: "Logged out",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{message: %{type: :string}}
            }
          ]
        }
      ],
      unauthorized: [
        description: "Unauthorized",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def logout(conn, _params) do
    refresh_token = get_refresh_token_from_cookie(conn)

    access_token =
      case get_req_header(conn, "authorization") do
        ["Bearer " <> token | _] -> token
        _ -> nil
      end

    results =
      [refresh_token, access_token]
      |> Enum.reject(&is_nil/1)
      |> Enum.map(&Guardian.revoke_token/1)

    if results != [] and Enum.any?(results, &match?({:error, _}, &1)) do
      conn
      |> put_status(:service_unavailable)
      |> json(%{error: "revocation_failed"})
    else
      conn
      |> delete_refresh_token_cookie()
      |> json(%{message: "logged_out"})
    end
  end

  operation :me,
    operation_id: "get_current_user",
    summary: "Get current authenticated user",
    security: [%{"bearer" => []}],
    responses: [
      ok: [
        description: "Current user",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                id: %{type: :string},
                email: %{type: :string},
                username: %{type: :string},
                first_name: %{type: :string},
                last_name: %{type: :string},
                totp_enabled: %{type: :boolean}
              }
            }
          ]
        }
      ],
      unauthorized: [
        description: "Unauthorized",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def me(conn, _params) do
    user = Guardian.Plug.current_resource(conn)

    json(conn, %{
      id: user.id,
      email: user.email,
      username: user.username,
      first_name: user.first_name,
      last_name: user.last_name,
      totp_enabled: user.totp_enabled || false
    })
  end

  operation :revoke,
    operation_id: "revoke_refresh_token",
    summary: "Revoke refresh token",
    request_body: [
      required: false,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{refresh_token: %{type: :string}}
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Token revoked",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{message: %{type: :string}}
            }
          ]
        }
      ],
      bad_request: [
        description: "Bad Request",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def revoke(conn, params) do
    # Try to get refresh token from cookie first, then from body
    refresh_token =
      get_refresh_token_from_cookie(conn) || Map.get(params, "refresh_token")

    case refresh_token do
      nil ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "refresh_token_missing"})

      token ->
        case Guardian.revoke_token(token) do
          :ok ->
            conn
            |> delete_refresh_token_cookie()
            |> json(%{message: "token_revoked"})

          {:error, _reason} ->
            conn
            |> put_status(:bad_request)
            |> json(%{error: "revocation_failed"})
        end
    end
  end

  # Email Verification

  operation :request_email_verification,
    operation_id: "request_email_verification",
    summary: "Request email verification (resend)",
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
      ok: [
        description: "Verification email sent",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{message: %{type: :string}}
            }
          ]
        }
      ],
      not_found: [
        description: "User not found",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def request_email_verification(conn, %{"email" => email}) do
    # Always return the same message to prevent email enumeration
    case Accounts.get_user_by_email(email) do
      nil ->
        :ok

      user ->
        unless user.email_verified do
          {:ok, _user, token} = Auth.generate_email_verification_token(user)
          AuthEmail.email_verification(user, token) |> Jutsu.Mailer.deliver()
        end
    end

    json(conn, %{message: "If the email exists, a verification link has been sent"})
  end

  operation :verify_email,
    operation_id: "verify_email",
    summary: "Verify email address",
    parameters: [
      token: [
        in: :path,
        description: "Verification token",
        required: true,
        schema: %{type: :string}
      ]
    ],
    responses: [
      ok: [
        description: "Email verified",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{message: %{type: :string}}
            }
          ]
        }
      ],
      bad_request: [
        description: "Invalid or expired token",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def verify_email(conn, %{"token" => token}) do
    case Auth.verify_email_token(token) do
      {:ok, _user} ->
        json(conn, %{message: "Email verified successfully"})

      {:error, :invalid_token} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "Invalid verification token"})

      {:error, :expired_token} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "Verification token expired. Please request a new one"})
    end
  end

  # Password Reset

  operation :request_password_reset,
    operation_id: "request_password_reset",
    summary: "Request password reset",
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
      ok: [
        description: "Reset email sent",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{message: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def request_password_reset(conn, %{"email" => email}) do
    case Accounts.get_user_by_email(email) do
      nil ->
        :ok

      user ->
        {:ok, _user, token} = Auth.generate_password_reset_token(user)
        AuthEmail.password_reset(user, token) |> Jutsu.Mailer.deliver()
    end

    json(conn, %{message: "If the email exists, a password reset link has been sent"})
  end

  operation :reset_password,
    operation_id: "reset_password",
    summary: "Reset password with token",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              token: %{type: :string},
              password: %{type: :string, minLength: 8}
            },
            required: [:token, :password]
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "Password reset",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{message: %{type: :string}}
            }
          ]
        }
      ],
      bad_request: [
        description: "Invalid or expired token",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def reset_password(conn, %{"token" => token, "password" => password}) do
    case Auth.reset_password(token, password) do
      {:ok, _user} ->
        json(conn, %{message: "Password reset successfully. Please log in with your new password"})

      {:error, :invalid_token} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "Invalid reset token"})

      {:error, :expired_token} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "Reset token expired. Please request a new one"})

      {:error, %Ecto.Changeset{} = changeset} ->
        conn
        |> put_status(:unprocessable_entity)
        |> put_view(json: JutsuWeb.ChangesetJSON)
        |> render(:error, changeset: changeset)

      {:error, _} ->
        conn
        |> put_status(:service_unavailable)
        |> json(%{error: "revocation_failed"})
    end
  end

  # Two-Factor Authentication

  operation :setup_2fa,
    operation_id: "setup_2fa",
    summary: "Setup two-factor authentication",
    security: [%{"bearer" => []}],
    request_body: [
      required: false,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              code: %{type: :string},
              backup_code: %{type: :string},
              password: %{type: :string}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "2FA setup initiated",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{
                secret: %{type: :string},
                backup_codes: %{type: :array, items: %{type: :string}},
                provisioning_uri: %{type: :string}
              }
            }
          ]
        }
      ],
      forbidden: [
        description: "Step-up authentication required",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def setup_2fa(conn, params) do
    user = Guardian.Plug.current_resource(conn)
    verified = Auth.step_up_verified?(user, params)

    if user.totp_enabled and not verified do
      conn
      |> put_status(:forbidden)
      |> json(%{error: "step_up_required"})
    else
      case Auth.generate_totp_secret(user, step_up_verified: verified) do
        {:ok, _user, secret, backup_codes, provisioning_uri} ->
          json(conn, %{
            secret: secret,
            backup_codes: backup_codes,
            provisioning_uri: provisioning_uri,
            message:
              "Scan the QR code with your authenticator app, then verify with a code to enable 2FA"
          })

        {:error, :step_up_required} ->
          conn
          |> put_status(:forbidden)
          |> json(%{error: "step_up_required"})

        {:error, :unavailable} ->
          conn
          |> put_status(:service_unavailable)
          |> json(%{error: "setup_unavailable"})

        {:error, changeset} ->
          conn
          |> put_status(:unprocessable_entity)
          |> put_view(json: JutsuWeb.ChangesetJSON)
          |> render(:error, changeset: changeset)
      end
    end
  end

  operation :enable_2fa,
    operation_id: "enable_2fa",
    summary: "Enable two-factor authentication",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{code: %{type: :string, minLength: 6, maxLength: 6}},
            required: [:code]
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "2FA enabled",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{message: %{type: :string}}
            }
          ]
        }
      ],
      bad_request: [
        description: "Invalid code",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def enable_2fa(conn, %{"code" => code}) do
    user = Guardian.Plug.current_resource(conn)

    case Auth.enable_totp(user, code) do
      {:ok, _user, access_token, refresh_token} ->
        conn
        |> put_refresh_token_cookie(refresh_token)
        |> json(%{
          message: "Two-factor authentication enabled successfully",
          access_token: access_token,
          refresh_token: refresh_token,
          token_type: "Bearer",
          expires_in: 900
        })

      {:error, :invalid_code} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "Invalid verification code"})

      {:error, :pending_secret_missing} ->
        conn
        |> put_status(:bad_request)
        |> json(%{error: "pending_secret_missing"})

      {:error, _} ->
        conn
        |> put_status(:service_unavailable)
        |> json(%{error: "unavailable"})
    end
  end

  operation :disable_2fa,
    operation_id: "disable_2fa",
    summary: "Disable two-factor authentication",
    security: [%{"bearer" => []}],
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              code: %{type: :string},
              backup_code: %{type: :string}
            }
          }
        ]
      }
    ],
    responses: [
      ok: [
        description: "2FA disabled",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{message: %{type: :string}}
            }
          ]
        }
      ],
      bad_request: [
        description: "Invalid code",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def disable_2fa(conn, params) do
    user = Guardian.Plug.current_resource(conn)

    # Verify with either TOTP code or backup code
    verified =
      cond do
        Map.has_key?(params, "code") ->
          Auth.verify_totp(user, params["code"])

        Map.has_key?(params, "backup_code") ->
          case Auth.verify_backup_code(user, params["backup_code"]) do
            {:ok, _} -> true
            _ -> false
          end

        true ->
          false
      end

    if verified do
      case Auth.disable_totp(user) do
        {:ok, _user} ->
          json(conn, %{message: "Two-factor authentication disabled"})

        {:error, _} ->
          conn
          |> put_status(:internal_server_error)
          |> json(%{error: "Failed to disable 2FA"})
      end
    else
      conn
      |> put_status(:bad_request)
      |> json(%{error: "Invalid verification code or backup code"})
    end
  end

  operation :verify_2fa,
    operation_id: "verify_2fa_code",
    summary: "Verify two-factor authentication code",
    request_body: [
      required: true,
      content: %{
        "application/json" => [
          schema: %{
            type: :object,
            properties: %{
              challenge_token: %{type: :string},
              code: %{type: :string},
              backup_code: %{type: :string}
            },
            required: [:challenge_token]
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
        description: "Unauthorized",
        content: %{
          "application/json" => [
            schema: %{
              type: :object,
              properties: %{error: %{type: :string}}
            }
          ]
        }
      ]
    ]

  def verify_2fa(conn, %{"challenge_token" => challenge_token} = params) do
    with {:ok, user_id} <- Auth.verify_2fa_challenge(challenge_token),
         user when not is_nil(user) <- Accounts.get_user(user_id),
         true <- user.totp_enabled do
      verified =
        cond do
          Map.has_key?(params, "code") ->
            Auth.verify_totp(user, params["code"])

          Map.has_key?(params, "backup_code") ->
            case Auth.verify_backup_code(user, params["backup_code"]) do
              {:ok, _updated_user} -> true
              _ -> false
            end

          true ->
            false
        end

      if verified do
        {:ok, _user, access_token, refresh_token} = Guardian.create_tokens(user)

        conn
        |> put_refresh_token_cookie(refresh_token)
        |> json(%{
          access_token: access_token,
          refresh_token: refresh_token,
          token_type: "Bearer",
          expires_in: 900,
          user_id: user.id
        })
      else
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "invalid_2fa_code"})
      end
    else
      _ ->
        conn
        |> put_status(:unauthorized)
        |> json(%{error: "invalid_credentials"})
    end
  end

  # Private helper functions

  defp put_refresh_token_cookie(conn, refresh_token) do
    put_resp_cookie(conn, "refresh_token", refresh_token,
      http_only: true,
      secure: Application.get_env(:jutsu, :env) == :prod,
      same_site: "Lax",
      max_age: 7 * 24 * 60 * 60,
      path: "/"
    )
  end

  defp get_refresh_token_from_cookie(conn) do
    conn.cookies["refresh_token"]
  end

  defp delete_refresh_token_cookie(conn) do
    delete_resp_cookie(conn, "refresh_token")
  end
end
