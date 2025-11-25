defmodule JutsuWeb.Auth.Guardian do
  use Guardian, otp_app: :jutsu
  alias Jutsu.Accounts
  alias JutsuWeb.Auth.TokenRevocation

  def subject_for_token(%{id: id}, _claims) do
    sub = to_string(id)
    {:ok, sub}
  end

  def subject_for_token(_, _) do
    {:error, :no_id_provided}
  end

  def resource_from_claims(%{"sub" => id} = claims) do
    # Check if token is revoked
    with {:ok, false} <- check_revocation(claims),
         user when not is_nil(user) <- Accounts.get_user!(id) do
      {:ok, user}
    else
      {:ok, true} -> {:error, :token_revoked}
      nil -> {:error, :not_found}
      {:error, reason} -> {:error, reason}
    end
  end

  def resource_from_claims(_claims) do
    {:error, :no_id_provided}
  end

  def authenticate(email, password) do
    case Accounts.get_user_by_email(email) do
      nil ->
        {:error, :unauthorized}

      user ->
        case validate_password(password, user.hashed_password) do
          true -> create_tokens(user)
          false -> {:error, :unauthorized}
        end
    end
  end

  @doc """
  Creates both access and refresh tokens for a user.
  """
  def create_tokens(user) do
    with {:ok, access_token, _access_claims} <-
           encode_and_sign(user, %{}, token_type: "access"),
         {:ok, refresh_token, _refresh_claims} <-
           encode_and_sign(user, %{}, token_type: "refresh") do
      {:ok, user, access_token, refresh_token}
    else
      {:error, reason} -> {:error, reason}
    end
  end

  @doc """
  Refreshes an access token using a refresh token.
  """
  def refresh_tokens(refresh_token) do
    with {:ok, %{"typ" => "refresh"} = claims, {new_access_token, _new_access_claims}} <-
           exchange(refresh_token, "refresh", "access"),
         {:ok, user} <- resource_from_claims(claims),
         {:ok, new_refresh_token, _new_refresh_claims} <-
           encode_and_sign(user, %{}, token_type: "refresh"),
         # Revoke old refresh token
         :ok <- revoke_token(refresh_token, claims) do
      {:ok, new_access_token, new_refresh_token}
    else
      {:ok, %{"typ" => _other}, _} -> {:error, :invalid_token_type}
      {:error, reason} -> {:error, reason}
      _ -> {:error, :invalid_token}
    end
  end

  @doc """
  Revokes a token by storing it in Redis.
  """
  def revoke_token(token, claims \\ nil) do
    claims = claims || get_claims(token)

    case claims do
      {:ok, %{"exp" => exp}} ->
        case TokenRevocation.revoke_token(token, exp) do
          {:ok, _} -> :ok
          {:error, reason} -> {:error, reason}
        end

      {:error, reason} ->
        {:error, reason}

      _ ->
        {:error, :invalid_token}
    end
  end

  @doc """
  Revokes all tokens for a user (logout from all devices).
  """
  def revoke_user_tokens(user_id) do
    case TokenRevocation.revoke_user_tokens(user_id) do
      {:ok, _} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  defp validate_password(password, hashed_password) do
    Argon2.verify_pass(password, hashed_password)
  end

  defp get_claims(token) do
    case decode_and_verify(__MODULE__, token) do
      {:ok, claims} -> {:ok, claims}
      {:error, reason} -> {:error, reason}
    end
  end

  defp check_revocation(%{"jti" => _jti, "sub" => user_id} = _claims) do
    # First check if all user tokens are revoked
    case TokenRevocation.user_tokens_revoked?(user_id) do
      {:ok, true} -> {:ok, true}
      {:ok, false} -> {:ok, false}
      {:error, _} -> {:ok, false}
    end
  end

  defp check_revocation(_claims), do: {:ok, false}
end
