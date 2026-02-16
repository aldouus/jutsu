defmodule Jutsu.RBACFixtures do
  @moduledoc """
  This module defines test helpers for creating
  entities via the `Jutsu.RBAC` context.
  """

  @doc """
  Generate a unique role name.
  """
  def unique_role_name, do: "some name#{System.unique_integer([:positive])}"

  @doc """
  Generate a role.
  """
  def role_fixture(attrs \\ %{}) do
    {:ok, role} =
      attrs
      |> Enum.into(%{
        description: "some description",
        name: unique_role_name(),
        scope: "some scope"
      })
      |> Jutsu.RBAC.create_role()

    role
  end

  @doc """
  Generate a unique permission name.
  """
  def unique_permission_name, do: "some name#{System.unique_integer([:positive])}"

  @doc """
  Generate a permission.
  """
  def permission_fixture(attrs \\ %{}) do
    {:ok, permission} =
      attrs
      |> Enum.into(%{
        description: "some description",
        name: unique_permission_name()
      })
      |> Jutsu.RBAC.create_permission()

    permission
  end

  @doc """
  Generate a role_permission.
  """
  def role_permission_fixture(attrs \\ %{}) do
    attrs =
      if Map.has_key?(attrs, :role_id) and Map.has_key?(attrs, :permission_id) do
        attrs
      else
        role = role_fixture()
        permission = permission_fixture()

        attrs
        |> Map.put_new(:role_id, role.id)
        |> Map.put_new(:permission_id, permission.id)
      end

    {:ok, role_permission} =
      attrs
      |> Jutsu.RBAC.create_role_permission()

    role_permission
  end

  @doc """
  Generate a user_role.
  """
  def user_role_fixture(attrs \\ %{}) do
    attrs =
      if Map.has_key?(attrs, :user_id) and Map.has_key?(attrs, :role_id) do
        attrs
      else
        user = Jutsu.AccountsFixtures.user_fixture()
        role = role_fixture()

        attrs
        |> Map.put_new(:user_id, user.id)
        |> Map.put_new(:role_id, role.id)
      end

    {:ok, user_role} =
      attrs
      |> Enum.into(%{
        granted_at: ~U[2025-09-15 14:08:00.000000Z],
        scope_id: "7488a646-e31f-11e4-aace-600308960662",
        scope_type: "some scope_type"
      })
      |> Jutsu.RBAC.create_user_role()

    user_role
  end
end
