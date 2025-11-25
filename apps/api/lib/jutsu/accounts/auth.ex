defmodule Jutsu.Accounts.Auth do
  @moduledoc """
  Authentication helper functions for email verification, password reset, and 2FA.
  """

  alias Jutsu.Accounts
  alias Jutsu.Accounts.User
  alias Jutsu.Repo

  @email_verification_validity_hours 24
  @password_reset_validity_hours 1

  # Email Verification

  @doc """
  Generates a secure email verification token and updates the user.
  Returns {:ok, user, token} or {:error, changeset}.
  """
  def generate_email_verification_token(user) do
    token = generate_secure_token()

    changeset =
      Ecto.Changeset.change(user, %{
        email_verification_token: token,
        email_verification_sent_at: DateTime.utc_now()
      })

    case Repo.update(changeset) do
      {:ok, user} -> {:ok, user, token}
      {:error, changeset} -> {:error, changeset}
    end
  end

  @doc """
  Verifies an email verification token and marks the email as verified.
  Returns {:ok, user} if valid, {:error, :invalid_token} or {:error, :expired_token} otherwise.
  """
  def verify_email_token(token) do
    case Accounts.get_user_by_email_verification_token(token) do
      nil ->
        {:error, :invalid_token}

      user ->
        if token_expired?(user.email_verification_sent_at, @email_verification_validity_hours) do
          {:error, :expired_token}
        else
          changeset =
            Ecto.Changeset.change(user, %{
              email_verified: true,
              email_verification_token: nil,
              email_verification_sent_at: nil
            })

          Repo.update(changeset)
        end
    end
  end

  @doc """
  Generates a secure password reset token and updates the user.
  Returns {:ok, user, token} or {:error, changeset}.
  """
  def generate_password_reset_token(user) do
    token = generate_secure_token()

    changeset =
      Ecto.Changeset.change(user, %{
        password_reset_token: token,
        password_reset_sent_at: DateTime.utc_now()
      })

    case Repo.update(changeset) do
      {:ok, user} -> {:ok, user, token}
      {:error, changeset} -> {:error, changeset}
    end
  end

  @doc """
  Verifies a password reset token.
  Returns {:ok, user} if valid, {:error, :invalid_token} or {:error, :expired_token} otherwise.
  """
  def verify_password_reset_token(token) do
    case Accounts.get_user_by_password_reset_token(token) do
      nil ->
        {:error, :invalid_token}

      user ->
        if token_expired?(user.password_reset_sent_at, @password_reset_validity_hours) do
          {:error, :expired_token}
        else
          {:ok, user}
        end
    end
  end

  @doc """
  Resets a user's password using a valid reset token.
  Returns {:ok, user} or {:error, changeset}.
  """
  def reset_password(token, new_password) do
    with {:ok, user} <- verify_password_reset_token(token) do
      changeset =
        user
        |> Ecto.Changeset.change(%{
          password: new_password,
          password_reset_token: nil,
          password_reset_sent_at: nil
        })
        |> User.changeset(%{password: new_password})

      case Repo.update(changeset) do
        {:ok, user} ->
          # Revoke all existing tokens when password changes
          JutsuWeb.Auth.Guardian.revoke_user_tokens(user.id)
          {:ok, user}

        {:error, changeset} ->
          {:error, changeset}
      end
    end
  end

  @doc """
  Generates a new TOTP secret and backup codes for a user.
  Does not enable 2FA yet - user must verify first.
  Returns {:ok, user, secret, backup_codes, provisioning_uri}.
  """
  def generate_totp_secret(user) do
    secret = NimbleTOTP.secret()
    backup_codes = generate_backup_codes(8)
    hashed_backup_codes = Enum.map(backup_codes, &Argon2.hash_pwd_salt/1)

    changeset =
      Ecto.Changeset.change(user, %{
        totp_secret: secret,
        totp_backup_codes: hashed_backup_codes,
        # Not enabled until verified
        totp_enabled: false
      })

    case Repo.update(changeset) do
      {:ok, user} ->
        # Generate provisioning URI for QR code
        issuer = Application.get_env(:jutsu, JutsuWeb.Auth.Guardian)[:issuer] || "Jutsu"

        provisioning_uri =
          NimbleTOTP.otpauth_uri("#{issuer}:#{user.email}", secret, issuer: issuer)

        {:ok, user, secret, backup_codes, provisioning_uri}

      {:error, changeset} ->
        {:error, changeset}
    end
  end

  @doc """
  Enables 2FA for a user after verifying a valid TOTP code.
  Returns {:ok, user} or {:error, :invalid_code}.
  """
  def enable_totp(user, code) do
    if verify_totp(user, code) do
      changeset = Ecto.Changeset.change(user, %{totp_enabled: true})
      Repo.update(changeset)
    else
      {:error, :invalid_code}
    end
  end

  @doc """
  Disables 2FA for a user.
  """
  def disable_totp(user) do
    changeset =
      Ecto.Changeset.change(user, %{
        totp_enabled: false,
        totp_secret: nil,
        totp_backup_codes: nil
      })

    Repo.update(changeset)
  end

  @doc """
  Verifies a TOTP code for a user.
  Returns true if valid, false otherwise.
  """
  def verify_totp(user, code) when is_binary(code) do
    if user.totp_secret do
      NimbleTOTP.valid?(user.totp_secret, code)
    else
      false
    end
  end

  def verify_totp(_user, _code), do: false

  @doc """
  Verifies a backup code for a user.
  Returns {:ok, user} if valid, {:error, :invalid_code} otherwise.
  The backup code is removed after successful use.
  """
  def verify_backup_code(user, code) do
    case user.totp_backup_codes do
      nil ->
        {:error, :invalid_code}

      backup_codes ->
        case Enum.find(backup_codes, fn hashed_code ->
               Argon2.verify_pass(code, hashed_code)
             end) do
          nil ->
            {:error, :invalid_code}

          matching_code ->
            # Remove the used backup code
            remaining_codes = List.delete(backup_codes, matching_code)

            changeset =
              Ecto.Changeset.change(user, %{
                totp_backup_codes: remaining_codes
              })

            case Repo.update(changeset) do
              {:ok, user} -> {:ok, user}
              {:error, _} -> {:error, :invalid_code}
            end
        end
    end
  end

  defp generate_secure_token do
    :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)
  end

  defp generate_backup_codes(count) do
    Enum.map(1..count, fn _ ->
      # Generate 8-character alphanumeric codes
      :crypto.strong_rand_bytes(6)
      |> Base.encode32(padding: false)
      |> binary_part(0, 8)
    end)
  end

  defp token_expired?(nil, _hours), do: true

  defp token_expired?(sent_at, hours) do
    expiry_time = DateTime.add(sent_at, hours * 3600, :second)
    DateTime.compare(DateTime.utc_now(), expiry_time) == :gt
  end
end
