defmodule Jutsu.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "users" do
    field(:first_name, :string)
    field(:last_name, :string)
    field(:username, :string)
    field(:email, :string)
    field(:hashed_password, :string)
    field(:password, :string, virtual: true)

    field(:email_verified, :boolean, default: false)
    field(:email_verification_token, :string)
    field(:email_verification_sent_at, :utc_datetime)

    field(:password_reset_token, :string)
    field(:password_reset_sent_at, :utc_datetime)

    field(:totp_secret, :string)
    field(:totp_enabled, :boolean, default: false)
    field(:totp_backup_codes, {:array, :string})

    field(:avatar_uploaded_at, :utc_datetime)

    timestamps(type: :utc_datetime)
  end

  def avatar_urls(%__MODULE__{avatar_uploaded_at: nil}), do: nil

  def avatar_urls(%__MODULE__{id: id, avatar_uploaded_at: _}) do
    Jutsu.Avatars.generate_urls(:user, id)
  end

  @doc false
  def changeset(user, attrs) do
    user
    |> cast(attrs, [:first_name, :last_name, :username, :email, :password])
    |> validate_required([:first_name, :last_name, :username, :email, :password])
    |> unique_constraint(:email)
    |> unique_constraint(:username)
    |> hash_password()
  end

  def registration_changeset(user, attrs) do
    user
    |> cast(attrs, [:first_name, :last_name, :username, :email, :password])
    |> validate_required([:first_name, :last_name, :username, :email, :password])
    |> unique_constraint(:email)
    |> unique_constraint(:username)
    |> hash_password()
  end

  def update_changeset(user, attrs) do
    user
    |> cast(attrs, [:first_name, :last_name, :username, :email, :password])
    |> validate_required([:first_name, :last_name, :username, :email])
    |> unique_constraint(:email)
    |> unique_constraint(:username)
    |> hash_password()
  end

  def avatar_changeset(user, attrs) do
    user
    |> cast(attrs, [:avatar_uploaded_at])
  end

  defp hash_password(%Ecto.Changeset{valid?: true, changes: %{password: password}} = changeset) do
    change(changeset, hashed_password: Argon2.hash_pwd_salt(password))
  end

  defp hash_password(changeset), do: changeset
end
