defmodule JutsuWeb.Auth.RuntimeSecrets do
  @moduledoc false

  @dev_jwt_secret "dev_secret_change_me"

  def jwt_secret!(env, secret) do
    secret = if is_binary(secret), do: String.trim(secret), else: secret

    cond do
      env == :prod and blank?(secret) ->
        raise ArgumentError,
              "JWT_SECRET environment variable is required in production"

      env == :prod and secret == @dev_jwt_secret ->
        raise ArgumentError,
              "JWT_SECRET must not be the public default (#{@dev_jwt_secret}) in production"

      blank?(secret) ->
        @dev_jwt_secret

      true ->
        secret
    end
  end

  def webauthn_rp!(env, rp_id, rp_origin) do
    if env == :prod do
      if blank?(rp_id) or blank?(rp_origin) do
        raise ArgumentError,
              "WEBAUTHN_RP_ID and WEBAUTHN_RP_ORIGIN are required in production"
      end

      {rp_id, rp_origin}
    else
      {rp_id || "localhost", rp_origin || "http://localhost:3000"}
    end
  end

  def dev_jwt_secret, do: @dev_jwt_secret

  defp blank?(nil), do: true
  defp blank?(""), do: true
  defp blank?(value) when is_binary(value), do: String.trim(value) == ""
  defp blank?(_), do: false
end
