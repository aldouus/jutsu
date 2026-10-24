defmodule Jutsu.Accounts.WebAuthn do
  @moduledoc """
  WebAuthn/FIDO2 context for passkey registration and authentication.
  """

  alias Jutsu.Accounts.Passkey
  alias Jutsu.Redis
  alias Jutsu.Repo
  import Ecto.Query

  @challenge_ttl 300

  def generate_registration_challenge(user) do
    challenge =
      Wax.new_registration_challenge(
        attestation: "none",
        user_verification: "required"
      )

    challenge_id = Base.url_encode64(:crypto.strong_rand_bytes(32), padding: false)
    store_challenge(challenge_id, challenge)

    existing_credentials =
      list_passkeys(user.id)
      |> Enum.map(fn pk ->
        %{id: Base.url_encode64(pk.credential_id, padding: false), type: "public-key"}
      end)

    rp = %{
      name: "Jutsu",
      id: webauthn_config(:rp_id)
    }

    user_entity = %{
      id: Base.url_encode64(user.id, padding: false),
      name: user.username || user.email,
      displayName: "#{user.first_name} #{user.last_name}" |> String.trim()
    }

    options = %{
      challenge: Base.url_encode64(challenge.bytes, padding: false),
      challenge_id: challenge_id,
      rp: rp,
      user: user_entity,
      pubKeyCredParams: [
        %{type: "public-key", alg: -7},
        %{type: "public-key", alg: -257}
      ],
      timeout: @challenge_ttl * 1000,
      attestation: "none",
      authenticatorSelection: %{
        residentKey: "preferred",
        userVerification: "required"
      },
      excludeCredentials: existing_credentials
    }

    {:ok, options}
  end

  def verify_registration(user, attestation_response, challenge_id) do
    response = attestation_response["response"] || %{}

    with {:ok, challenge} <- get_challenge(challenge_id),
         attestation_object <- Base.url_decode64!(response["attestationObject"], padding: false),
         client_data_json_raw <- Base.url_decode64!(response["clientDataJSON"], padding: false),
         {:ok, {auth_data, _attestation_result}} <-
           Wax.register(attestation_object, client_data_json_raw, challenge) do
      credential_id = auth_data.attested_credential_data.credential_id
      public_key = auth_data.attested_credential_data.credential_public_key
      aaguid = auth_data.attested_credential_data.aaguid

      transports = Map.get(response, "transports", [])

      attrs = %{
        user_id: user.id,
        credential_id: credential_id,
        public_key: :erlang.term_to_binary(public_key),
        sign_count: auth_data.sign_count,
        aaguid: aaguid,
        transports: transports
      }

      %Passkey{}
      |> Passkey.changeset(attrs)
      |> Repo.insert()
    else
      {:error, reason} -> {:error, reason}
    end
  end

  def generate_authentication_challenge(user_id \\ nil) do
    credentials =
      if user_id do
        list_passkeys(user_id)
        |> Enum.map(fn pk ->
          %{
            id: Base.url_encode64(pk.credential_id, padding: false),
            type: "public-key",
            transports: pk.transports || []
          }
        end)
      else
        []
      end

    challenge = Wax.new_authentication_challenge(user_verification: "preferred")

    challenge_id = Base.url_encode64(:crypto.strong_rand_bytes(32), padding: false)
    store_challenge(challenge_id, challenge)

    options = %{
      challenge: Base.url_encode64(challenge.bytes, padding: false),
      challenge_id: challenge_id,
      timeout: @challenge_ttl * 1000,
      rpId: webauthn_config(:rp_id),
      userVerification: "preferred",
      allowCredentials: credentials
    }

    {:ok, options}
  end

  def verify_authentication(assertion_response, challenge_id) do
    response = assertion_response["response"] || %{}

    with {:ok, challenge} <- get_challenge(challenge_id),
         raw_id <- Base.url_decode64!(assertion_response["rawId"], padding: false),
         auth_data_bin <- Base.url_decode64!(response["authenticatorData"], padding: false),
         signature <- Base.url_decode64!(response["signature"], padding: false),
         client_data_json_raw <- Base.url_decode64!(response["clientDataJSON"], padding: false),
         {:ok, passkey} <- find_passkey_by_credential_id(raw_id) do
      cose_key = :erlang.binary_to_term(passkey.public_key, [:safe])

      case Wax.authenticate(raw_id, auth_data_bin, signature, client_data_json_raw, challenge, [
             {passkey.credential_id, cose_key}
           ]) do
        {:ok, auth_data} ->
          case update_passkey_usage(passkey, auth_data.sign_count) do
            {:ok, _} ->
              user = Repo.get!(Jutsu.Accounts.User, passkey.user_id)
              {:ok, user}

            {:error, reason} ->
              {:error, reason}
          end

        {:error, reason} ->
          {:error, reason}
      end
    else
      {:error, reason} -> {:error, reason}
    end
  end

  def list_passkeys(user_id) do
    Passkey
    |> where([p], p.user_id == ^user_id)
    |> order_by([p], desc: p.inserted_at)
    |> Repo.all()
  end

  def delete_passkey(id, user_id) do
    case Repo.get_by(Passkey, id: id, user_id: user_id) do
      nil -> {:error, :not_found}
      passkey -> Repo.delete(passkey)
    end
  end

  def update_passkey_name(id, user_id, name) do
    case Repo.get_by(Passkey, id: id, user_id: user_id) do
      nil -> {:error, :not_found}
      passkey -> passkey |> Passkey.rename_changeset(%{name: name}) |> Repo.update()
    end
  end

  # Challenge storage via Redis

  defp store_challenge(challenge_id, challenge) do
    data = :erlang.term_to_binary(challenge)
    Redis.command(["SETEX", "webauthn_challenge:#{challenge_id}", @challenge_ttl, data])
    :ok
  end

  defp get_challenge(challenge_id) do
    case Redis.command(["GETDEL", "webauthn_challenge:#{challenge_id}"]) do
      {:ok, nil} ->
        {:error, :challenge_not_found}

      {:ok, data} ->
        {:ok, :erlang.binary_to_term(data, [:safe])}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp find_passkey_by_credential_id(credential_id) do
    case Repo.get_by(Passkey, credential_id: credential_id) do
      nil -> {:error, :credential_not_found}
      passkey -> {:ok, passkey}
    end
  end

  defp update_passkey_usage(passkey, sign_count) do
    if passkey.sign_count > 0 and sign_count <= passkey.sign_count do
      {:error, :cloned_authenticator}
    else
      passkey
      |> Ecto.Changeset.change(%{
        sign_count: sign_count,
        last_used_at: DateTime.utc_now() |> DateTime.truncate(:second)
      })
      |> Repo.update()
    end
  end

  defp webauthn_config(key) do
    Application.get_env(:jutsu, :webauthn)[key]
  end
end
