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

    timestamps(type: :utc_datetime)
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

  defp hash_password(%Ecto.Changeset{valid?: true, changes: %{password: password}} = changeset) do
    change(changeset, hashed_password: Argon2.hash_pwd_salt(password))
  end

  defp hash_password(changeset), do: changeset
end
