defmodule Jutsu.Repo.Migrations.SeedActionsPermissions do
  use Ecto.Migration

  def up do
    permissions = [
      %{name: "actions:read", description: "View workflow runs, logs, and runners"},
      %{name: "actions:write", description: "Trigger re-runs and cancel workflows"},
      %{name: "actions:admin", description: "Manage runners, secrets, and variables"}
    ]

    for perm <- permissions do
      execute("""
      INSERT INTO permissions (id, name, description, inserted_at, updated_at)
      VALUES (gen_random_uuid(), '#{perm.name}', '#{perm.description}', NOW(), NOW())
      ON CONFLICT (name) DO NOTHING
      """)
    end

    # Role-permission assignments
    assignments = [
      # Owner gets all actions permissions
      {"owner", "actions:read"},
      {"owner", "actions:write"},
      {"owner", "actions:admin"},
      # Maintainer gets all actions permissions
      {"maintainer", "actions:read"},
      {"maintainer", "actions:write"},
      {"maintainer", "actions:admin"},
      # Developer gets read + write
      {"developer", "actions:read"},
      {"developer", "actions:write"},
      # Read gets read only
      {"read", "actions:read"}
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
    # Remove role_permissions for actions permissions
    execute("""
    DELETE FROM role_permissions
    WHERE permission_id IN (
      SELECT id FROM permissions WHERE name IN ('actions:read', 'actions:write', 'actions:admin')
    )
    """)

    execute("DELETE FROM permissions WHERE name IN ('actions:read', 'actions:write', 'actions:admin')")
  end
end
