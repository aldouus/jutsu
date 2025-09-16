defmodule Jutsu.RBACTest do
  use Jutsu.DataCase

  alias Jutsu.RBAC

  describe "roles" do
    alias Jutsu.RBAC.Role

    import Jutsu.RBACFixtures

    @invalid_attrs %{name: nil, scope: nil, description: nil}

    test "list_roles/0 returns all roles" do
      role = role_fixture()
      assert RBAC.list_roles() == [role]
    end

    test "get_role!/1 returns the role with given id" do
      role = role_fixture()
      assert RBAC.get_role!(role.id) == role
    end

    test "create_role/1 with valid data creates a role" do
      valid_attrs = %{name: "some name", scope: "some scope", description: "some description"}

      assert {:ok, %Role{} = role} = RBAC.create_role(valid_attrs)
      assert role.name == "some name"
      assert role.scope == "some scope"
      assert role.description == "some description"
    end

    test "create_role/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = RBAC.create_role(@invalid_attrs)
    end

    test "update_role/2 with valid data updates the role" do
      role = role_fixture()
      update_attrs = %{name: "some updated name", scope: "some updated scope", description: "some updated description"}

      assert {:ok, %Role{} = role} = RBAC.update_role(role, update_attrs)
      assert role.name == "some updated name"
      assert role.scope == "some updated scope"
      assert role.description == "some updated description"
    end

    test "update_role/2 with invalid data returns error changeset" do
      role = role_fixture()
      assert {:error, %Ecto.Changeset{}} = RBAC.update_role(role, @invalid_attrs)
      assert role == RBAC.get_role!(role.id)
    end

    test "delete_role/1 deletes the role" do
      role = role_fixture()
      assert {:ok, %Role{}} = RBAC.delete_role(role)
      assert_raise Ecto.NoResultsError, fn -> RBAC.get_role!(role.id) end
    end

    test "change_role/1 returns a role changeset" do
      role = role_fixture()
      assert %Ecto.Changeset{} = RBAC.change_role(role)
    end
  end

  describe "permissions" do
    alias Jutsu.RBAC.Permission

    import Jutsu.RBACFixtures

    @invalid_attrs %{name: nil, description: nil}

    test "list_permissions/0 returns all permissions" do
      permission = permission_fixture()
      assert RBAC.list_permissions() == [permission]
    end

    test "get_permission!/1 returns the permission with given id" do
      permission = permission_fixture()
      assert RBAC.get_permission!(permission.id) == permission
    end

    test "create_permission/1 with valid data creates a permission" do
      valid_attrs = %{name: "some name", description: "some description"}

      assert {:ok, %Permission{} = permission} = RBAC.create_permission(valid_attrs)
      assert permission.name == "some name"
      assert permission.description == "some description"
    end

    test "create_permission/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = RBAC.create_permission(@invalid_attrs)
    end

    test "update_permission/2 with valid data updates the permission" do
      permission = permission_fixture()
      update_attrs = %{name: "some updated name", description: "some updated description"}

      assert {:ok, %Permission{} = permission} = RBAC.update_permission(permission, update_attrs)
      assert permission.name == "some updated name"
      assert permission.description == "some updated description"
    end

    test "update_permission/2 with invalid data returns error changeset" do
      permission = permission_fixture()
      assert {:error, %Ecto.Changeset{}} = RBAC.update_permission(permission, @invalid_attrs)
      assert permission == RBAC.get_permission!(permission.id)
    end

    test "delete_permission/1 deletes the permission" do
      permission = permission_fixture()
      assert {:ok, %Permission{}} = RBAC.delete_permission(permission)
      assert_raise Ecto.NoResultsError, fn -> RBAC.get_permission!(permission.id) end
    end

    test "change_permission/1 returns a permission changeset" do
      permission = permission_fixture()
      assert %Ecto.Changeset{} = RBAC.change_permission(permission)
    end
  end

  describe "role_permissions" do
    alias Jutsu.RBAC.RolePermission

    import Jutsu.RBACFixtures

    @invalid_attrs %{}

    test "list_role_permissions/0 returns all role_permissions" do
      role_permission = role_permission_fixture()
      assert RBAC.list_role_permissions() == [role_permission]
    end

    test "get_role_permission!/1 returns the role_permission with given id" do
      role_permission = role_permission_fixture()
      assert RBAC.get_role_permission!(role_permission.id) == role_permission
    end

    test "create_role_permission/1 with valid data creates a role_permission" do
      valid_attrs = %{}

      assert {:ok, %RolePermission{} = role_permission} = RBAC.create_role_permission(valid_attrs)
    end

    test "create_role_permission/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = RBAC.create_role_permission(@invalid_attrs)
    end

    test "update_role_permission/2 with valid data updates the role_permission" do
      role_permission = role_permission_fixture()
      update_attrs = %{}

      assert {:ok, %RolePermission{} = role_permission} = RBAC.update_role_permission(role_permission, update_attrs)
    end

    test "update_role_permission/2 with invalid data returns error changeset" do
      role_permission = role_permission_fixture()
      assert {:error, %Ecto.Changeset{}} = RBAC.update_role_permission(role_permission, @invalid_attrs)
      assert role_permission == RBAC.get_role_permission!(role_permission.id)
    end

    test "delete_role_permission/1 deletes the role_permission" do
      role_permission = role_permission_fixture()
      assert {:ok, %RolePermission{}} = RBAC.delete_role_permission(role_permission)
      assert_raise Ecto.NoResultsError, fn -> RBAC.get_role_permission!(role_permission.id) end
    end

    test "change_role_permission/1 returns a role_permission changeset" do
      role_permission = role_permission_fixture()
      assert %Ecto.Changeset{} = RBAC.change_role_permission(role_permission)
    end
  end

  describe "user_roles" do
    alias Jutsu.RBAC.UserRole

    import Jutsu.RBACFixtures

    @invalid_attrs %{scope_id: nil, scope_type: nil, granted_at: nil}

    test "list_user_roles/0 returns all user_roles" do
      user_role = user_role_fixture()
      assert RBAC.list_user_roles() == [user_role]
    end

    test "get_user_role!/1 returns the user_role with given id" do
      user_role = user_role_fixture()
      assert RBAC.get_user_role!(user_role.id) == user_role
    end

    test "create_user_role/1 with valid data creates a user_role" do
      valid_attrs = %{scope_id: "7488a646-e31f-11e4-aace-600308960662", scope_type: "some scope_type", granted_at: ~U[2025-09-15 14:08:00.000000Z]}

      assert {:ok, %UserRole{} = user_role} = RBAC.create_user_role(valid_attrs)
      assert user_role.scope_id == "7488a646-e31f-11e4-aace-600308960662"
      assert user_role.scope_type == "some scope_type"
      assert user_role.granted_at == ~U[2025-09-15 14:08:00.000000Z]
    end

    test "create_user_role/1 with invalid data returns error changeset" do
      assert {:error, %Ecto.Changeset{}} = RBAC.create_user_role(@invalid_attrs)
    end

    test "update_user_role/2 with valid data updates the user_role" do
      user_role = user_role_fixture()
      update_attrs = %{scope_id: "7488a646-e31f-11e4-aace-600308960668", scope_type: "some updated scope_type", granted_at: ~U[2025-09-16 14:08:00.000000Z]}

      assert {:ok, %UserRole{} = user_role} = RBAC.update_user_role(user_role, update_attrs)
      assert user_role.scope_id == "7488a646-e31f-11e4-aace-600308960668"
      assert user_role.scope_type == "some updated scope_type"
      assert user_role.granted_at == ~U[2025-09-16 14:08:00.000000Z]
    end

    test "update_user_role/2 with invalid data returns error changeset" do
      user_role = user_role_fixture()
      assert {:error, %Ecto.Changeset{}} = RBAC.update_user_role(user_role, @invalid_attrs)
      assert user_role == RBAC.get_user_role!(user_role.id)
    end

    test "delete_user_role/1 deletes the user_role" do
      user_role = user_role_fixture()
      assert {:ok, %UserRole{}} = RBAC.delete_user_role(user_role)
      assert_raise Ecto.NoResultsError, fn -> RBAC.get_user_role!(user_role.id) end
    end

    test "change_user_role/1 returns a user_role changeset" do
      user_role = user_role_fixture()
      assert %Ecto.Changeset{} = RBAC.change_user_role(user_role)
    end
  end
end
