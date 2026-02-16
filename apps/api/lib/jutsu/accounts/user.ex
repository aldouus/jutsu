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

    has_many :emails, Jutsu.Accounts.UserEmail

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
    |> validate_required([:username, :email, :password])
    |> unique_constraint(:email)
    |> unique_constraint(:username)
    |> validate_password_strength()
    |> hash_password()
  end

  def registration_changeset(user, attrs) do
    user
    |> cast(attrs, [:first_name, :last_name, :username, :email, :password])
    |> validate_required([:username, :email, :password])
    |> unique_constraint(:email)
    |> unique_constraint(:username)
    |> validate_password_strength()
    |> hash_password()
  end

  def update_changeset(user, attrs) do
    user
    |> cast(attrs, [:first_name, :last_name, :username, :email, :password])
    |> validate_required([:username, :email])
    |> unique_constraint(:email)
    |> unique_constraint(:username)
    |> validate_password_strength()
    |> hash_password()
  end

  def avatar_changeset(user, attrs) do
    user
    |> cast(attrs, [:avatar_uploaded_at])
  end

  @min_password_length 8
  @min_zxcvbn_score 2

  defp validate_password_strength(%Ecto.Changeset{changes: %{password: password}} = changeset)
       when is_binary(password) do
    changeset
    |> validate_length(:password, min: @min_password_length)
    |> maybe_check_zxcvbn(password)
  end

  defp validate_password_strength(changeset), do: changeset

  defp maybe_check_zxcvbn(%Ecto.Changeset{valid?: true} = changeset, password) do
    user_inputs =
      [get_field(changeset, :username), get_field(changeset, :email)]
      |> Enum.reject(&is_nil/1)

    result = ZXCVBN.zxcvbn(password, user_inputs)

    if result.score < @min_zxcvbn_score do
      message =
        case result do
          %{feedback: %{warning: warning}} when warning != nil and warning != "" -> warning
          _ -> "is too weak"
        end

      add_error(changeset, :password, message)
    else
      changeset
    end
  end

  defp maybe_check_zxcvbn(changeset, _password), do: changeset

  defp hash_password(%Ecto.Changeset{valid?: true, changes: %{password: password}} = changeset) do
    change(changeset, hashed_password: Argon2.hash_pwd_salt(password))
  end

  defp hash_password(changeset), do: changeset
end
