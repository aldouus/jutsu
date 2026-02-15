defmodule Jutsu.Accounts.UserEmail do
  use Ecto.Schema
  import Ecto.Changeset
  import Ecto.Query

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "user_emails" do
    belongs_to :user, Jutsu.Accounts.User
    field :email, :string
    field :verified, :boolean, default: false
    field :verification_token, :string
    field :verification_sent_at, :utc_datetime
    field :is_primary, :boolean, default: false

    timestamps(type: :utc_datetime)
  end

  @max_emails_per_user 10

  def changeset(user_email, attrs) do
    user_email
    |> cast(attrs, [:user_id, :email, :verified, :verification_token, :verification_sent_at, :is_primary])
    |> validate_required([:user_id, :email])
    |> validate_format(:email, ~r/^[^\s@]+@[^\s@]+\.[^\s@]+$/, message: "must be a valid email address")
    |> update_change(:email, &String.downcase/1)
    |> validate_email_count_limit()
    |> unique_constraint(:email)
    |> foreign_key_constraint(:user_id)
  end

  defp validate_email_count_limit(changeset) do
    case get_field(changeset, :user_id) do
      nil ->
        changeset

      user_id ->
        count =
          Jutsu.Repo.aggregate(
            from(e in __MODULE__, where: e.user_id == ^user_id),
            :count
          )

        if count >= @max_emails_per_user do
          add_error(changeset, :user_id, "maximum of #{@max_emails_per_user} emails reached")
        else
          changeset
        end
    end
  end
end
