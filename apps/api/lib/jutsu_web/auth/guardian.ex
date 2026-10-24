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

  @doc """
  Adds JTI (JWT ID) to token claims for revocation support.
  """
  def build_claims(claims, _resource, _opts) do
    {:ok, Map.put(claims, "jti", generate_jti())}
  end

  defp generate_jti do
    :crypto.strong_rand_bytes(16) |> Base.url_encode64(padding: false)
  end

  def resource_from_claims(%{"typ" => typ}) when typ != "access" do
    {:error, :invalid_token_type}
  end

  def resource_from_claims(%{"sub" => id} = claims) do
    with {:ok, false} <- check_revocation(claims),
         user when not is_nil(user) <- Accounts.get_user(id) do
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
        Argon2.no_user_verify()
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
    with {:ok, {_old_token, %{"typ" => "refresh"} = old_claims},
          {new_access_token, _new_access_claims}} <-
           exchange(refresh_token, "refresh", "access"),
         {:ok, false} <- check_revocation(old_claims),
         user when not is_nil(user) <- Accounts.get_user(old_claims["sub"]),
         {:ok, new_refresh_token, _new_refresh_claims} <-
           encode_and_sign(user, %{}, token_type: "refresh"),
         :ok <- revoke_token(refresh_token, old_claims) do
      {:ok, new_access_token, new_refresh_token}
    else
      {:ok, true} -> {:error, :token_revoked}
      {:ok, {_, %{"typ" => _other}}, _} -> {:error, :invalid_token_type}
      {:error, reason} -> {:error, reason}
      _ -> {:error, :invalid_token}
    end
  end

  @doc """
  Revokes a token by storing it in Redis.
  """
  def revoke_token(token, claims \\ nil) do
    claims = claims || get_claims(token)

    # Handle both wrapped {:ok, claims} and unwrapped claims map
    exp =
      case claims do
        {:ok, %{"exp" => e}} -> e
        %{"exp" => e} -> e
        _ -> nil
      end

    case exp do
      nil ->
        {:error, :invalid_token}

      exp ->
        case TokenRevocation.revoke_token(token, exp) do
          {:ok, _} -> :ok
          {:error, reason} -> {:error, reason}
        end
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

  defp check_revocation(%{"jti" => jti, "sub" => user_id}) do
    case TokenRevocation.user_tokens_revoked?(user_id) do
      {:ok, true} ->
        {:ok, true}

      {:ok, false} ->
        TokenRevocation.jti_revoked?(jti)

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp check_revocation(_claims), do: {:error, :revocation_unavailable}
end
