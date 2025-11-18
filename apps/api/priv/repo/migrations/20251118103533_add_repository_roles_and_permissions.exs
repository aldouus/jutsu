defmodule Jutsu.Repo.Migrations.AddRepositoryRolesAndPermissions do
  use Ecto.Migration

  def up do
    # Insert new repository-scoped roles
    execute """
    INSERT INTO roles (id, name, scope, description, inserted_at, updated_at)
    VALUES
      (gen_random_uuid(), 'owner', 'repo', 'Full control over repository including deletion and transfer', NOW(), NOW()),
      (gen_random_uuid(), 'developer', 'repo', 'Push code, create pull requests, and manage own branches', NOW(), NOW()),
      (gen_random_uuid(), 'read', 'repo', 'Read-only access to clone and view repository', NOW(), NOW())
    ON CONFLICT (name) DO NOTHING
    """

    # Insert new granular permissions
    execute """
    INSERT INTO permissions (id, name, description, inserted_at, updated_at)
    VALUES
      (gen_random_uuid(), 'system:admin', 'Full system administration access', NOW(), NOW()),
      (gen_random_uuid(), 'repo:delete', 'Delete repository', NOW(), NOW()),
      (gen_random_uuid(), 'repo:admin', 'Manage repository settings and transfer ownership', NOW(), NOW()),
      (gen_random_uuid(), 'repo:maintain', 'Manage branches, merge PRs, manage releases', NOW(), NOW())
    ON CONFLICT (name) DO NOTHING
    """

    # Map system:admin permission to admin role
    execute """
    INSERT INTO role_permissions (id, role_id, permission_id, inserted_at, updated_at)
    SELECT gen_random_uuid(), r.id, p.id, NOW(), NOW()
    FROM roles r, permissions p
    WHERE r.name = 'admin' AND p.name = 'system:admin'
    ON CONFLICT (role_id, permission_id) DO NOTHING
    """

    # Map permissions to owner role
    execute """
    INSERT INTO role_permissions (id, role_id, permission_id, inserted_at, updated_at)
    SELECT gen_random_uuid(), r.id, p.id, NOW(), NOW()
    FROM roles r, permissions p
    WHERE r.name = 'owner' AND p.name IN ('repo:delete', 'repo:admin', 'repo:maintain', 'repo:write', 'repo:read')
    ON CONFLICT (role_id, permission_id) DO NOTHING
    """

    # Map permissions to maintainer role
    execute """
    INSERT INTO role_permissions (id, role_id, permission_id, inserted_at, updated_at)
    SELECT gen_random_uuid(), r.id, p.id, NOW(), NOW()
    FROM roles r, permissions p
    WHERE r.name = 'maintainer' AND p.name IN ('repo:maintain', 'repo:write', 'repo:read')
    ON CONFLICT (role_id, permission_id) DO NOTHING
    """

    # Map permissions to developer role
    execute """
    INSERT INTO role_permissions (id, role_id, permission_id, inserted_at, updated_at)
    SELECT gen_random_uuid(), r.id, p.id, NOW(), NOW()
    FROM roles r, permissions p
    WHERE r.name = 'developer' AND p.name IN ('repo:write', 'repo:read')
    ON CONFLICT (role_id, permission_id) DO NOTHING
    """

    # Map permissions to read role
    execute """
    INSERT INTO role_permissions (id, role_id, permission_id, inserted_at, updated_at)
    SELECT gen_random_uuid(), r.id, p.id, NOW(), NOW()
    FROM roles r, permissions p
    WHERE r.name = 'read' AND p.name = 'repo:read'
    ON CONFLICT (role_id, permission_id) DO NOTHING
    """

    # Migrate existing maintainer user_roles to owner role for repository owners
    # This identifies users who are owners of repositories (via repositories.owner_user_id)
    # and updates their maintainer role to owner role for those repositories
    execute """
    UPDATE user_roles ur
    SET role_id = (SELECT id FROM roles WHERE name = 'owner')
    FROM repositories r
    WHERE ur.scope_type = 'repo'
      AND ur.scope_id = r.id
      AND ur.user_id = r.owner_user_id
      AND ur.role_id = (SELECT id FROM roles WHERE name = 'maintainer')
    """
  end

  def down do
    # Revert owner user_roles back to maintainer
    execute """
    UPDATE user_roles ur
    SET role_id = (SELECT id FROM roles WHERE name = 'maintainer')
    FROM repositories r
    WHERE ur.scope_type = 'repo'
      AND ur.scope_id = r.id
      AND ur.user_id = r.owner_user_id
      AND ur.role_id = (SELECT id FROM roles WHERE name = 'owner')
    """

    # Delete role_permissions for new roles
    execute """
    DELETE FROM role_permissions
    WHERE role_id IN (SELECT id FROM roles WHERE name IN ('owner', 'developer', 'read'))
       OR permission_id IN (SELECT id FROM permissions WHERE name IN ('system:admin', 'repo:delete', 'repo:admin', 'repo:maintain'))
    """

    # Delete new permissions
    execute """
    DELETE FROM permissions
    WHERE name IN ('system:admin', 'repo:delete', 'repo:admin', 'repo:maintain')
    """

    # Delete new roles
    execute """
    DELETE FROM roles
    WHERE name IN ('owner', 'developer', 'read')
    """
  end
end
