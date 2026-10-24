defmodule Jutsu.Accounts.Auth do
  @moduledoc """
  Authentication helper functions for email verification, password reset, and 2FA.
  """

  import Ecto.Query

  alias Jutsu.Accounts
  alias Jutsu.Accounts.User
  alias Jutsu.Repo

  @email_verification_validity_hours 24
  @password_reset_validity_hours 1
  @two_factor_challenge_ttl 300
  @pending_totp_ttl 600

  # Email Verification

  @doc """
  Generates a secure email verification token and updates the user.
  Returns {:ok, user, token} or {:error, changeset}.
  The raw token is returned for inclusion in the email link.
  Only a SHA-256 hash of the token is stored in the database.
  """
  def generate_email_verification_token(user) do
    token = generate_secure_token()
    token_hash = hash_token(token)

    changeset =
      Ecto.Changeset.change(user, %{
        email_verification_token: token_hash,
        email_verification_sent_at: DateTime.utc_now() |> DateTime.truncate(:second)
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
    token_hash = hash_token(token)

    case Accounts.get_user_by_email_verification_token(token_hash) do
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
  The raw token is returned for inclusion in the email link.
  Only a SHA-256 hash of the token is stored in the database.
  """
  def generate_password_reset_token(user) do
    token = generate_secure_token()
    token_hash = hash_token(token)

    changeset =
      Ecto.Changeset.change(user, %{
        password_reset_token: token_hash,
        password_reset_sent_at: DateTime.utc_now() |> DateTime.truncate(:second)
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
    token_hash = hash_token(token)

    case Accounts.get_user_by_password_reset_token(token_hash) do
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
          case JutsuWeb.Auth.Guardian.revoke_user_tokens(user.id) do
            :ok -> {:ok, user}
            {:error, reason} -> {:error, reason}
          end

        {:error, changeset} ->
          {:error, changeset}
      end
    end
  end

  # Two-Factor Authentication

  @doc """
  Generates a new TOTP secret and backup codes for a user.
  Does not enable 2FA yet - user must verify first.
  Returns {:ok, user, secret, backup_codes, provisioning_uri}.
  """
  def generate_totp_secret(user, opts \\ []) do
    if user.totp_enabled and not Keyword.get(opts, :step_up_verified, false) do
      {:error, :step_up_required}
    else
      secret = NimbleTOTP.secret()
      encoded_secret = Base.encode32(secret, padding: false)
      backup_codes = generate_backup_codes(8)
      hashed_backup_codes = Enum.map(backup_codes, &Argon2.hash_pwd_salt/1)
      encrypted_secret = encrypt_totp_secret(encoded_secret)

      payload =
        Jason.encode!(%{
          "encrypted_secret" => encrypted_secret,
          "hashed_backup_codes" => hashed_backup_codes
        })

      case Jutsu.Redis.command(["SETEX", pending_totp_key(user.id), @pending_totp_ttl, payload]) do
        {:ok, _} ->
          issuer = Application.get_env(:jutsu, JutsuWeb.Auth.Guardian)[:issuer] || "Jutsu"

          provisioning_uri =
            NimbleTOTP.otpauth_uri("#{issuer}:#{user.email}", secret, issuer: issuer)

          {:ok, user, encoded_secret, backup_codes, provisioning_uri}

        {:error, _} ->
          {:error, :unavailable}
      end
    end
  end

  @doc """
  Enables 2FA for a user after verifying a valid TOTP code.
  Returns {:ok, user} or {:error, :invalid_code}.
  """
  def enable_totp(user, code) do
    case take_pending_totp(user.id) do
      {:ok, pending} ->
        if verify_encrypted_totp(pending["encrypted_secret"], code) do
          changeset =
            Ecto.Changeset.change(user, %{
              totp_secret: pending["encrypted_secret"],
              totp_backup_codes: pending["hashed_backup_codes"],
              totp_enabled: true
            })

          with {:ok, user} <- Repo.update(changeset),
               {:ok, user, access_token, refresh_token} <-
                 JutsuWeb.Auth.Guardian.create_tokens(user),
               {:ok, claims} <- JutsuWeb.Auth.Guardian.decode_and_verify(access_token),
               :ok <-
                 JutsuWeb.Auth.Guardian.revoke_user_tokens(user.id, claims["iat"] - 1) do
            {:ok, user, access_token, refresh_token}
          end
        else
          store_pending_totp(user.id, pending)
          {:error, :invalid_code}
        end

      {:error, reason} ->
        {:error, reason}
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
  Accepts codes from the current and previous time step to account
  for clock skew between server and authenticator app (RFC 6238 Section 5.2).
  Returns true if valid, false otherwise.
  """
  def verify_totp(user, code) when is_binary(code) do
    verify_encrypted_totp(user.totp_secret, code)
  end

  def verify_totp(_user, _code), do: false

  def verify_password(%User{hashed_password: hash}, password)
      when is_binary(hash) and is_binary(password) do
    Argon2.verify_pass(password, hash)
  end

  def verify_password(_user, _password), do: false

  @doc """
  Verifies a backup code for a user.
  Returns {:ok, user} if valid, {:error, :invalid_code} otherwise.
  The backup code is removed after successful use.
  """
  def verify_backup_code(user, code) do
    result =
      Repo.transaction(fn ->
        locked =
          User
          |> where([u], u.id == ^user.id)
          |> lock("FOR UPDATE")
          |> Repo.one()

        case locked do
          nil ->
            Repo.rollback(:invalid_code)

          locked ->
            consume_backup_code(locked, code)
        end
      end)

    case result do
      {:ok, updated} -> {:ok, updated}
      {:error, :invalid_code} -> {:error, :invalid_code}
      {:error, _} -> {:error, :invalid_code}
    end
  end

  def step_up_verified?(user, params) do
    cond do
      is_binary(params["code"]) and params["code"] != "" ->
        verify_totp(user, params["code"])

      is_binary(params["backup_code"]) and params["backup_code"] != "" ->
        match?({:ok, _}, verify_backup_code(user, params["backup_code"]))

      is_binary(params["password"]) and params["password"] != "" ->
        verify_password(user, params["password"])

      true ->
        false
    end
  end

  # 2FA Challenge Tokens (used to avoid re-sending password during 2FA verification)

  @doc """
  Creates a short-lived 2FA challenge token stored in Redis.
  This token proves the user already passed password verification.
  Returns the challenge token string.
  """
  def create_2fa_challenge(user_id) do
    token = generate_secure_token()

    case Jutsu.Redis.command([
           "SETEX",
           "2fa_challenge:#{token}",
           @two_factor_challenge_ttl,
           user_id
         ]) do
      {:ok, _} -> {:ok, token}
      {:error, _} -> {:error, :unavailable}
    end
  end

  @doc """
  Verifies a 2FA challenge token and returns the user_id.
  The token is consumed (deleted) on successful verification.
  Returns {:ok, user_id} or {:error, :invalid_challenge}.
  """
  def verify_2fa_challenge(token) do
    case Jutsu.Redis.command(["GETDEL", "2fa_challenge:#{token}"]) do
      {:ok, nil} ->
        {:error, :invalid_challenge}

      {:ok, user_id} ->
        {:ok, user_id}

      {:error, _} ->
        {:error, :invalid_challenge}
    end
  end

  # Private helpers

  defp generate_secure_token do
    :crypto.strong_rand_bytes(32) |> Base.url_encode64(padding: false)
  end

  defp hash_token(token) do
    :crypto.hash(:sha256, token) |> Base.url_encode64(padding: false)
  end

  defp generate_backup_codes(count) do
    Enum.map(1..count, fn _ ->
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

  # TOTP secret encryption using the app's secret_key_base
  # Uses AES-256-GCM for authenticated encryption

  defp encryption_key do
    secret = Application.get_env(:jutsu, JutsuWeb.Endpoint)[:secret_key_base]
    :crypto.hash(:sha256, secret)
  end

  defp pending_totp_key(user_id), do: "pending_totp:#{user_id}"

  defp consume_backup_code(user, code) do
    case user.totp_backup_codes do
      nil ->
        Repo.rollback(:invalid_code)

      backup_codes ->
        case Enum.find(backup_codes, fn hashed_code ->
               Argon2.verify_pass(code, hashed_code)
             end) do
          nil ->
            Repo.rollback(:invalid_code)

          matching_code ->
            remaining_codes = List.delete(backup_codes, matching_code)

            case user
                 |> Ecto.Changeset.change(%{totp_backup_codes: remaining_codes})
                 |> Repo.update() do
              {:ok, updated} -> updated
              {:error, _} -> Repo.rollback(:invalid_code)
            end
        end
    end
  end

  defp take_pending_totp(user_id) do
    case Jutsu.Redis.command(["GETDEL", pending_totp_key(user_id)]) do
      {:ok, nil} ->
        {:error, :pending_secret_missing}

      {:ok, payload} ->
        {:ok, Jason.decode!(payload)}

      {:error, _} ->
        {:error, :unavailable}
    end
  end

  defp store_pending_totp(user_id, pending) do
    Jutsu.Redis.command([
      "SETEX",
      pending_totp_key(user_id),
      @pending_totp_ttl,
      Jason.encode!(pending)
    ])
  end

  defp verify_encrypted_totp(nil, _code), do: false

  defp verify_encrypted_totp(encrypted, code) when is_binary(code) do
    code = String.trim(code)
    encoded_secret = decrypt_totp_secret(encrypted)
    secret = Base.decode32!(encoded_secret, padding: false)
    time = System.os_time(:second)

    NimbleTOTP.valid?(secret, code, time: time) or
      NimbleTOTP.valid?(secret, code, time: time - 30)
  end

  defp encrypt_totp_secret(plaintext) do
    key = encryption_key()
    iv = :crypto.strong_rand_bytes(12)
    {ciphertext, tag} = :crypto.crypto_one_time_aead(:aes_256_gcm, key, iv, plaintext, "", true)
    Base.url_encode64(iv <> tag <> ciphertext, padding: false)
  end

  defp decrypt_totp_secret(encrypted) do
    key = encryption_key()
    data = Base.url_decode64!(encrypted, padding: false)
    <<iv::binary-12, tag::binary-16, ciphertext::binary>> = data
    :crypto.crypto_one_time_aead(:aes_256_gcm, key, iv, ciphertext, "", tag, false)
  end
end
