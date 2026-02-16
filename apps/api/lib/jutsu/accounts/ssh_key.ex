defmodule Jutsu.Accounts.SSHKey do
  use Ecto.Schema
  import Ecto.Changeset
  import Ecto.Query

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "ssh_keys" do
    belongs_to :user, Jutsu.Accounts.User
    field :name, :string
    field :public_key_openssh, :string
    field :fingerprint_sha256, :string
    field :key_type, :string
    field :last_used_at, :utc_datetime

    timestamps(type: :utc_datetime)
  end

  @allowed_key_types ~w(ssh-ed25519 ssh-rsa ecdsa-sha2-nistp256 ecdsa-sha2-nistp384 ecdsa-sha2-nistp521 sk-ssh-ed25519@openssh.com sk-ecdsa-sha2-nistp256@openssh.com)
  @max_key_length 2048
  @max_keys_per_user 50

  def changeset(ssh_key, attrs) do
    ssh_key
    |> cast(attrs, [:user_id, :name, :public_key_openssh])
    |> validate_required([:user_id, :public_key_openssh])
    |> validate_length(:name, max: 100)
    |> validate_length(:public_key_openssh, max: @max_key_length)
    |> validate_and_parse_public_key()
    |> validate_key_count_limit()
    |> unique_constraint(:fingerprint_sha256)
    |> unique_constraint([:user_id, :name])
    |> foreign_key_constraint(:user_id)
  end

  defp validate_and_parse_public_key(changeset) do
    case get_change(changeset, :public_key_openssh) do
      nil ->
        changeset

      raw_key ->
        raw_key = String.trim(raw_key)

        case parse_openssh_key(raw_key) do
          {:ok, key_type, key_blob} ->
            if key_type in @allowed_key_types do
              fingerprint = compute_fingerprint(key_blob)

              if key_type == "ssh-rsa" do
                case check_rsa_key_strength(key_blob) do
                  :ok ->
                    changeset
                    |> put_change(:public_key_openssh, raw_key)
                    |> put_change(:key_type, key_type)
                    |> put_change(:fingerprint_sha256, fingerprint)

                  {:error, msg} ->
                    add_error(changeset, :public_key_openssh, msg)
                end
              else
                changeset
                |> put_change(:public_key_openssh, raw_key)
                |> put_change(:key_type, key_type)
                |> put_change(:fingerprint_sha256, fingerprint)
              end
            else
              add_error(changeset, :public_key_openssh, "unsupported key type: #{key_type}")
            end

          {:error, msg} ->
            add_error(changeset, :public_key_openssh, msg)
        end
    end
  end

  defp validate_key_count_limit(changeset) do
    case get_field(changeset, :user_id) do
      nil ->
        changeset

      user_id ->
        count =
          Jutsu.Repo.aggregate(
            from(k in __MODULE__, where: k.user_id == ^user_id),
            :count
          )

        if count >= @max_keys_per_user do
          add_error(changeset, :user_id, "maximum of #{@max_keys_per_user} SSH keys reached")
        else
          changeset
        end
    end
  end

  defp parse_openssh_key(raw_key) do
    parts = String.split(raw_key, " ", parts: 3)

    case parts do
      [key_type, b64_data | _] ->
        case Base.decode64(b64_data) do
          {:ok, key_blob} ->
            case verify_blob_type(key_type, key_blob) do
              :ok -> {:ok, key_type, key_blob}
              {:error, _} = err -> err
            end

          :error ->
            {:error, "invalid base64 encoding in public key"}
        end

      _ ->
        {:error, "invalid OpenSSH public key format"}
    end
  end

  defp verify_blob_type(claimed_type, key_blob) do
    case key_blob do
      <<len::32, embedded_type::binary-size(len), _rest::binary>> ->
        if embedded_type == claimed_type do
          :ok
        else
          {:error, "key type mismatch: header says #{claimed_type}, blob contains #{embedded_type}"}
        end

      _ ->
        {:error, "malformed key blob"}
    end
  end

  @doc false
  def compute_fingerprint(key_blob) do
    hash = :crypto.hash(:sha256, key_blob)
    "SHA256:" <> Base.encode64(hash, padding: false)
  end

  # RSA key blob: string "ssh-rsa", mpint e, mpint n
  defp check_rsa_key_strength(key_blob) do
    try do
      <<type_len::32, _type::binary-size(type_len), e_len::32, _e::binary-size(e_len),
        n_len::32, n::binary-size(n_len), _rest::binary>> = key_blob

      bit_length = bit_length_of(n)

      if bit_length >= 2048 do
        :ok
      else
        {:error, "RSA key must be at least 2048 bits (got #{bit_length})"}
      end
    rescue
      _ -> {:error, "could not determine RSA key strength"}
    end
  end

  defp bit_length_of(<<>>), do: 0
  defp bit_length_of(<<0, rest::binary>>), do: bit_length_of(rest)

  defp bit_length_of(<<first_byte, rest::binary>>) do
    significant_bits = floor(:math.log2(first_byte)) + 1
    significant_bits + byte_size(rest) * 8
  end
end
