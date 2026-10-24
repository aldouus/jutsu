defmodule Jutsu.Actions.Secrets do
  import Ecto.Query
  alias Jutsu.Repo
  alias Jutsu.Actions.{Secret, Crypto}

  def list_secrets(owner_type, owner_id) do
    from(s in Secret,
      where: s.owner_type == ^owner_type,
      where: s.owner_id == ^owner_id,
      order_by: [asc: s.name],
      select: %{id: s.id, name: s.name, inserted_at: s.inserted_at, updated_at: s.updated_at}
    )
    |> Repo.all()
  end

  def create_secret(attrs) do
    {encrypted_value, iv} = Crypto.encrypt_secret(attrs[:value] || attrs["value"])

    %Secret{}
    |> Secret.changeset(
      Map.merge(attrs, %{encrypted_value: encrypted_value, encryption_iv: iv})
      |> Map.drop([:value, "value"])
    )
    |> Repo.insert()
  end

  def delete_secret(owner_type, owner_id, name) do
    case Repo.get_by(Secret, owner_type: owner_type, owner_id: owner_id, name: name) do
      nil -> {:error, :not_found}
      secret -> Repo.delete(secret)
    end
  end

  def fetch_decrypted_secrets(owner_type, owner_id) do
    from(s in Secret,
      where: s.owner_type == ^owner_type,
      where: s.owner_id == ^owner_id
    )
    |> Repo.all()
    |> Enum.reduce_while({:ok, %{}}, fn secret, {:ok, acc} ->
      case Crypto.decrypt_secret(secret.encrypted_value, secret.encryption_iv) do
        value when is_binary(value) ->
          {:cont, {:ok, Map.put(acc, secret.name, value)}}

        _ ->
          {:halt, {:error, :decrypt_failed}}
      end
    end)
  end

  def get_decrypted_secrets(owner_type, owner_id) do
    case fetch_decrypted_secrets(owner_type, owner_id) do
      {:ok, secrets} -> secrets
      {:error, _} -> %{}
    end
  end
end
