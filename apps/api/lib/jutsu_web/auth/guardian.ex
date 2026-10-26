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

  def refresh_tokens(refresh_token) do
    with {:ok, %{"typ" => "refresh"} = old_claims} <-
           decode_and_verify(refresh_token, %{"typ" => "refresh"}),
         {:ok, false} <- check_user_cutoff(old_claims),
         :ok <- consume_refresh(old_claims),
         user when not is_nil(user) <- Accounts.get_user(old_claims["sub"]),
         {:ok, new_access_token, _new_access_claims} <-
           encode_and_sign(user, %{}, token_type: "access"),
         {:ok, new_refresh_token, _new_refresh_claims} <-
           encode_and_sign(user, %{}, token_type: "refresh") do
      {:ok, new_access_token, new_refresh_token}
    else
      {:ok, true} -> {:error, :token_revoked}
      {:error, reason} -> {:error, reason}
      _ -> {:error, :invalid_token}
    end
  end

  def revoke_token(token, claims \\ nil) do
    claims =
      case claims do
        %{"jti" => _, "exp" => _} = decoded -> {:ok, decoded}
        {:ok, %{"jti" => _, "exp" => _} = decoded} -> {:ok, decoded}
        _ -> get_claims(token)
      end

    case claims do
      {:ok, %{"jti" => jti, "exp" => exp}} ->
        case TokenRevocation.revoke_jti(jti, exp) do
          {:ok, _} -> :ok
          {:error, reason} -> {:error, reason}
        end

      _ ->
        {:error, :invalid_token}
    end
  end

  def revoke_user_tokens(user_id, cutoff \\ nil) do
    case TokenRevocation.revoke_user_tokens(user_id, cutoff) do
      {:ok, _} -> :ok
      {:error, reason} -> {:error, reason}
    end
  end

  defp validate_password(password, hashed_password) do
    Argon2.verify_pass(password, hashed_password)
  end

  defp get_claims(token) do
    decode_and_verify(token)
  end

  defp consume_refresh(%{"jti" => jti, "exp" => exp}) do
    TokenRevocation.consume_jti(jti, exp)
  end

  defp consume_refresh(_), do: {:error, :invalid_token}

  defp check_revocation(claims) do
    with {:ok, false} <- check_user_cutoff(claims),
         %{"jti" => jti} <- claims do
      TokenRevocation.jti_revoked?(jti)
    else
      {:ok, true} -> {:ok, true}
      {:error, reason} -> {:error, reason}
      _ -> {:error, :revocation_unavailable}
    end
  end

  defp check_user_cutoff(%{"sub" => user_id} = claims) do
    iat = claims["iat"]

    case TokenRevocation.user_token_cutoff(user_id) do
      {:ok, nil} ->
        {:ok, false}

      {:ok, :all} ->
        {:ok, true}

      {:ok, cutoff} when is_integer(iat) and is_integer(cutoff) and iat >= cutoff ->
        {:ok, false}

      {:ok, _cutoff} ->
        {:ok, true}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp check_user_cutoff(_claims), do: {:error, :revocation_unavailable}
end
