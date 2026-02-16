defmodule Jutsu.AccountsFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Jutsu.Accounts` context.
  """

  @doc """
  Generate a unique user email.
  """
  def unique_user_email, do: "some email#{System.unique_integer([:positive])}"

  @doc """
  Generate a unique user username.
  """
  def unique_user_username, do: "some username#{System.unique_integer([:positive])}"

  @doc """
  Generate a user.
  """
  def user_fixture(attrs \\ %{}) do
    {:ok, user} =
      attrs
      |> Enum.into(%{
        email: unique_user_email(),
        password: "Tr0ub4dor&3xmpl",
        first_name: "Test",
        last_name: "User",
        username: unique_user_username()
      })
      |> Jutsu.Accounts.create_user()

    user
  end

  @doc """
  Generate a unique team email.
  """
  def unique_team_email, do: "some email#{System.unique_integer([:positive])}"

  @doc """
  Generate a unique team slug.
  """
  def unique_team_slug, do: "some slug#{System.unique_integer([:positive])}"

  @doc """
  Generate a team.
  """
  def team_fixture(attrs \\ %{}) do
    {:ok, team} =
      attrs
      |> Enum.into(%{
        email: unique_team_email(),
        name: "some name",
        slug: unique_team_slug()
      })
      |> Jutsu.Accounts.create_team()

    team
  end

  @doc """
  Generate a team_member.
  """
  def team_member_fixture(attrs \\ %{}) do
    attrs =
      if Map.has_key?(attrs, :team_id) and Map.has_key?(attrs, :user_id) do
        attrs
      else
        team = team_fixture()
        user = user_fixture()

        attrs
        |> Map.put_new(:team_id, team.id)
        |> Map.put_new(:user_id, user.id)
      end

    {:ok, team_member} =
      attrs
      |> Enum.into(%{
        joined_at: ~U[2025-09-15 14:05:00.000000Z]
      })
      |> Jutsu.Accounts.create_team_member()

    team_member
  end

  @doc """
  Grant system admin role to a user. Creates the admin role if it doesn't already exist.
  """
  def make_admin(user) do
    import Ecto.Query

    admin_role =
      case Jutsu.Repo.one(from r in Jutsu.RBAC.Role, where: r.name == "admin" and r.scope == "system") do
        nil ->
          {:ok, role} =
            Jutsu.RBAC.create_role(%{name: "admin", scope: "system", description: "System admin"})
          role

        role ->
          role
      end

    {:ok, _user_role} =
      Jutsu.RBAC.create_user_role(%{
        user_id: user.id,
        role_id: admin_role.id,
        scope_type: "system",
        scope_id: nil,
        granted_at: DateTime.utc_now()
      })

    user
  end
end
