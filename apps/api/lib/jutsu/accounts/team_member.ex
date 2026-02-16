defmodule Jutsu.Accounts.TeamMember do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  schema "team_members" do
    field :joined_at, :utc_datetime_usec
    belongs_to :team, Jutsu.Accounts.Team
    belongs_to :user, Jutsu.Accounts.User
    belongs_to :inviter, Jutsu.Accounts.User, foreign_key: :invited_by

    timestamps(type: :utc_datetime)
  end

  @doc false
  def changeset(team_member, attrs) do
    team_member
    |> cast(attrs, [:team_id, :user_id, :invited_by, :joined_at])
    |> validate_required([:team_id, :user_id])
    |> unique_constraint([:team_id, :user_id])
    |> foreign_key_constraint(:team_id)
    |> foreign_key_constraint(:user_id)
    |> foreign_key_constraint(:invited_by)
  end
end
