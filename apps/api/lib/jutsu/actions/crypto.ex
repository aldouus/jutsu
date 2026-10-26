defmodule Jutsu.Actions.Crypto do
  @moduledoc false

  @hash_algorithm :sha256
  @aead_cipher :aes_256_gcm
  @aead_tag_length 16

  # Token generation

  def generate_token(byte_size \\ 32) do
    :crypto.strong_rand_bytes(byte_size)
  end

  def generate_token_hex(byte_size \\ 32) do
    byte_size |> generate_token() |> Base.encode16(case: :lower)
  end

  # HMAC-SHA256 token hashing with salt

  def hash_token(token) when is_binary(token) do
    salt = :crypto.strong_rand_bytes(16)
    hash = :crypto.mac(:hmac, @hash_algorithm, salt, token)
    {hash, salt}
  end

  def verify_token(token, stored_hash, stored_salt) do
    computed_hash = :crypto.mac(:hmac, @hash_algorithm, stored_salt, token)
    Plug.Crypto.secure_compare(computed_hash, stored_hash)
  end

  # AES-256-GCM secret encryption

  def encrypt_secret(plaintext) do
    key = secret_key()
    iv = :crypto.strong_rand_bytes(12)

    {ciphertext, tag} =
      :crypto.crypto_one_time_aead(@aead_cipher, key, iv, plaintext, "", @aead_tag_length, true)

    {ciphertext <> tag, iv}
  end

  def decrypt_secret(encrypted_value, iv)
      when is_binary(encrypted_value) and is_binary(iv) and
             byte_size(encrypted_value) > @aead_tag_length do
    key = secret_key()
    tag_start = byte_size(encrypted_value) - @aead_tag_length
    <<ciphertext::binary-size(tag_start), tag::binary-size(@aead_tag_length)>> = encrypted_value
    :crypto.crypto_one_time_aead(@aead_cipher, key, iv, ciphertext, "", tag, false)
  end

  def decrypt_secret(_encrypted_value, _iv), do: :error

  # Runner UUID generation

  def generate_runner_uuid do
    Ecto.UUID.generate()
  end

  # Deterministic int64 from UUID (same formula as Connect-RPC handler)
  def uuid_to_int_id(uuid) when is_binary(uuid) do
    <<int::64-signed, _rest::binary>> = :crypto.hash(:sha256, uuid)
    abs(int)
  end

  defp secret_key do
    Application.get_env(:jutsu, :actions)[:secret_key] ||
      raise "ACTIONS_SECRET_KEY not configured"
  end
end
