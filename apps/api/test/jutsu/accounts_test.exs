defmodule Jutsu.AccountsTest do
  use Jutsu.DataCase

  alias Jutsu.Accounts

  describe "users" do
    alias Jutsu.Accounts.User

    import Jutsu.AccountsFixtures

    @invalid_attrs %{username: nil, role: nil, email: nil, hashed_password: nil}

    test "list_users/0 returns all users" do
      user = user_fixture()
      assert Accounts.list_users() == [user]
    end

    test "get_user!/1 returns the user with given id" do
      user = user_fixture()
      assert Accounts.get_user!(user.id) == user
    end

    test "create_user/1 with valid data creates a user" do
      valid_attrs = %{username: "some username", role: "some role", email: "some email", hashed_password: "some hashed_password"}

      assert {:ok, %User{} = user} = Accounts.create_user(valid_attrs)
      assert user.username == "some username"
      assert user.role == "some role"
      assert user.email == "some email"
      assert user.hashed_password == "some hashed_password"
    end

    test "create_user/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Accounts.create_user(@invalid_attrs)
    end

    test "update_user/2 with valid data updates the user" do
      user = user_fixture()
      update_attrs = %{username: "some updated username", role: "some updated role", email: "some updated email", hashed_password: "some updated hashed_password"}

      assert {:ok, %User{} = user} = Accounts.update_user(user, update_attrs)
      assert user.username == "some updated username"
      assert user.role == "some updated role"
      assert user.email == "some updated email"
      assert user.hashed_password == "some updated hashed_password"
    end

    test "update_user/2 with invalid data returns error changeset" do
      user = user_fixture()
      assert {:error, %Ecto.Changeset{}} = Accounts.update_user(user, @invalid_attrs)
      assert user == Accounts.get_user!(user.id)
    end

    test "delete_user/1 deletes the user" do
      user = user_fixture()
      assert {:ok, %User{}} = Accounts.delete_user(user)
      assert_raise Ecto.NoResultsError, fn -> Accounts.get_user!(user.id) end
    end

    test "change_user/1 returns a user changeset" do
      user = user_fixture()
      assert %Ecto.Changeset{} = Accounts.change_user(user)
    end
  end

  describe "teams" do
    alias Jutsu.Accounts.Team

    import Jutsu.AccountsFixtures

    @invalid_attrs %{name: nil, slug: nil, email: nil}

    test "list_teams/0 returns all teams" do
      team = team_fixture()
      assert Accounts.list_teams() == [team]
    end

    test "get_team!/1 returns the team with given id" do
      team = team_fixture()
      assert Accounts.get_team!(team.id) == team
    end

    test "create_team/1 with valid data creates a team" do
      valid_attrs = %{name: "some name", slug: "some slug", email: "some email"}

      assert {:ok, %Team{} = team} = Accounts.create_team(valid_attrs)
      assert team.name == "some name"
      assert team.slug == "some slug"
      assert team.email == "some email"
    end

    test "create_team/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Accounts.create_team(@invalid_attrs)
    end

    test "update_team/2 with valid data updates the team" do
      team = team_fixture()
      update_attrs = %{name: "some updated name", slug: "some updated slug", email: "some updated email"}

      assert {:ok, %Team{} = team} = Accounts.update_team(team, update_attrs)
      assert team.name == "some updated name"
      assert team.slug == "some updated slug"
      assert team.email == "some updated email"
    end

    test "update_team/2 with invalid data returns error changeset" do
      team = team_fixture()
      assert {:error, %Ecto.Changeset{}} = Accounts.update_team(team, @invalid_attrs)
      assert team == Accounts.get_team!(team.id)
    end

    test "delete_team/1 deletes the team" do
      team = team_fixture()
      assert {:ok, %Team{}} = Accounts.delete_team(team)
      assert_raise Ecto.NoResultsError, fn -> Accounts.get_team!(team.id) end
    end

    test "change_team/1 returns a team changeset" do
      team = team_fixture()
      assert %Ecto.Changeset{} = Accounts.change_team(team)
    end
  end

  describe "team_members" do
    alias Jutsu.Accounts.TeamMember

    import Jutsu.AccountsFixtures

    @invalid_attrs %{joined_at: nil}

    test "list_team_members/0 returns all team_members" do
      team_member = team_member_fixture()
      assert Accounts.list_team_members() == [team_member]
    end

    test "get_team_member!/1 returns the team_member with given id" do
      team_member = team_member_fixture()
      assert Accounts.get_team_member!(team_member.id) == team_member
    end

    test "create_team_member/1 with valid data creates a team_member" do
      valid_attrs = %{joined_at: ~U[2025-09-15 14:05:00.000000Z]}

      assert {:ok, %TeamMember{} = team_member} = Accounts.create_team_member(valid_attrs)
      assert team_member.joined_at == ~U[2025-09-15 14:05:00.000000Z]
    end

    test "create_team_member/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = Accounts.create_team_member(@invalid_attrs)
    end

    test "update_team_member/2 with valid data updates the team_member" do
      team_member = team_member_fixture()
      update_attrs = %{joined_at: ~U[2025-09-16 14:05:00.000000Z]}

      assert {:ok, %TeamMember{} = team_member} = Accounts.update_team_member(team_member, update_attrs)
      assert team_member.joined_at == ~U[2025-09-16 14:05:00.000000Z]
    end

    test "update_team_member/2 with invalid data returns error changeset" do
      team_member = team_member_fixture()
      assert {:error, %Ecto.Changeset{}} = Accounts.update_team_member(team_member, @invalid_attrs)
      assert team_member == Accounts.get_team_member!(team_member.id)
    end

    test "delete_team_member/1 deletes the team_member" do
      team_member = team_member_fixture()
      assert {:ok, %TeamMember{}} = Accounts.delete_team_member(team_member)
      assert_raise Ecto.NoResultsError, fn -> Accounts.get_team_member!(team_member.id) end
    end

    test "change_team_member/1 returns a team_member changeset" do
      team_member = team_member_fixture()
      assert %Ecto.Changeset{} = Accounts.change_team_member(team_member)
    end
  end
end
