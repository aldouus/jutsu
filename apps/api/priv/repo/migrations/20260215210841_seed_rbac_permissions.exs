defmodule Jutsu.Repo.Migrations.SeedRbacPermissions do
  use Ecto.Migration

  def up do
    # Ensure all roles exist
    roles = [
      %{name: "admin", scope: "system", description: "Administrator"},
      %{name: "owner", scope: "repo", description: "Full control over repository including deletion and transfer"},
      %{name: "maintainer", scope: "repo", description: "Manage code, branches, releases, and lower-level roles"},
      %{name: "developer", scope: "repo", description: "Push code, create pull requests, and manage own branches"},
      %{name: "read", scope: "repo", description: "Read-only access to clone and view repository"}
    ]

    for role <- roles do
      execute("""
      INSERT INTO roles (id, name, scope, description, inserted_at, updated_at)
      VALUES (gen_random_uuid(), '#{role.name}', '#{role.scope}', '#{role.description}', NOW(), NOW())
      ON CONFLICT (name) DO NOTHING
      """)
    end

    # Ensure all permissions exist
    permissions = [
      %{name: "manage_all", description: "Full access (legacy)"},
      %{name: "system:admin", description: "Full system administration access"},
      %{name: "repo:delete", description: "Delete repository"},
      %{name: "repo:admin", description: "Manage repository settings and transfer ownership"},
      %{name: "repo:maintain", description: "Manage branches, merge PRs, manage releases"},
      %{name: "repo:read", description: "Read repository"},
      %{name: "repo:write", description: "Write to repository"}
    ]

    for perm <- permissions do
      execute("""
      INSERT INTO permissions (id, name, description, inserted_at, updated_at)
      VALUES (gen_random_uuid(), '#{perm.name}', '#{perm.description}', NOW(), NOW())
      ON CONFLICT (name) DO NOTHING
      """)
    end

    # Role-permission assignments: {role_name, permission_name}
    assignments = [
      # Admin
      {"admin", "manage_all"},
      {"admin", "system:admin"},
      # Owner
      {"owner", "repo:delete"},
      {"owner", "repo:admin"},
      {"owner", "repo:maintain"},
      {"owner", "repo:write"},
      {"owner", "repo:read"},
      # Maintainer
      {"maintainer", "repo:maintain"},
      {"maintainer", "repo:write"},
      {"maintainer", "repo:read"},
      # Developer
      {"developer", "repo:write"},
      {"developer", "repo:read"},
      # Read
      {"read", "repo:read"}
    ]

    for {role_name, perm_name} <- assignments do
      execute("""
      INSERT INTO role_permissions (id, role_id, permission_id, inserted_at, updated_at)
      SELECT gen_random_uuid(), r.id, p.id, NOW(), NOW()
      FROM roles r, permissions p
      WHERE r.name = '#{role_name}' AND p.name = '#{perm_name}'
      ON CONFLICT (role_id, permission_id) DO NOTHING
      """)
    end
  end

  def down do
    # No-op: removing seed data could break existing role assignments
  end
end
