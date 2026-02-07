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
        password: "password123456",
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
    {:ok, team_member} =
      attrs
      |> Enum.into(%{
        joined_at: ~U[2025-09-15 14:05:00.000000Z]
      })
      |> Jutsu.Accounts.create_team_member()

    team_member
  end
end
