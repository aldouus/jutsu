# Script for populating the database. You can run it as:
#
#     mix run priv/repo/seeds.exs
#
# Inside the script, you can read and write to any of your
# repositories directly:
#
#     Jutsu.Repo.insert!(%Jutsu.SomeSchema{})
#
# We recommend using the bang functions (`insert!`, `update!`
# and so on) as they will fail if something goes wrong.

alias Jutsu.Repo
alias Jutsu.Accounts
alias Jutsu.Accounts.User
alias Jutsu.RBAC.{Role, Permission, RolePermission}
alias Jutsu.RBAC.UserRole

upsert = fn changeset_fun, struct_mod, attrs, unique_fields ->
  struct_mod
  |> struct()
  |> changeset_fun.(attrs)
  |> Repo.insert(
    on_conflict: {:replace_all_except, [:id, :inserted_at]},
    conflict_target: unique_fields
  )
end

{:ok, _admin_role} =
  upsert.(
    fn r, a -> Role.changeset(r, a) end,
    Role,
    %{name: "admin", scope: "system", description: "Administrator"},
    :name
  )

# Repository-scoped roles
{:ok, _owner_role} =
  upsert.(
    fn r, a -> Role.changeset(r, a) end,
    Role,
    %{name: "owner", scope: "repo", description: "Full control over repository including deletion and transfer"},
    :name
  )

{:ok, _maint_role} =
  upsert.(
    fn r, a -> Role.changeset(r, a) end,
    Role,
    %{name: "maintainer", scope: "repo", description: "Manage code, branches, releases, and lower-level roles"},
    :name
  )

{:ok, _dev_role} =
  upsert.(
    fn r, a -> Role.changeset(r, a) end,
    Role,
    %{name: "developer", scope: "repo", description: "Push code, create pull requests, and manage own branches"},
    :name
  )

{:ok, _read_role} =
  upsert.(
    fn r, a -> Role.changeset(r, a) end,
    Role,
    %{name: "read", scope: "repo", description: "Read-only access to clone and view repository"},
    :name
  )

# System permissions
{:ok, _perm_manage} =
  upsert.(
    fn p, a -> Permission.changeset(p, a) end,
    Permission,
    %{name: "manage_all", description: "Full access (legacy)"},
    :name
  )

{:ok, _perm_system_admin} =
  upsert.(
    fn p, a -> Permission.changeset(p, a) end,
    Permission,
    %{name: "system:admin", description: "Full system administration access"},
    :name
  )

# Repository permissions
{:ok, _perm_repo_delete} =
  upsert.(
    fn p, a -> Permission.changeset(p, a) end,
    Permission,
    %{name: "repo:delete", description: "Delete repository"},
    :name
  )

{:ok, _perm_repo_admin} =
  upsert.(
    fn p, a -> Permission.changeset(p, a) end,
    Permission,
    %{name: "repo:admin", description: "Manage repository settings and transfer ownership"},
    :name
  )

{:ok, _perm_repo_maintain} =
  upsert.(
    fn p, a -> Permission.changeset(p, a) end,
    Permission,
    %{name: "repo:maintain", description: "Manage branches, merge PRs, manage releases"},
    :name
  )

{:ok, _perm_repo_read} =
  upsert.(
    fn p, a -> Permission.changeset(p, a) end,
    Permission,
    %{name: "repo:read", description: "Read repository"},
    :name
  )

{:ok, _perm_repo_write} =
  upsert.(
    fn p, a -> Permission.changeset(p, a) end,
    Permission,
    %{name: "repo:write", description: "Write to repository"},
    :name
  )

# Fetch role and permission IDs
admin_role_id = Repo.get_by!(Role, name: "admin").id
owner_role_id = Repo.get_by!(Role, name: "owner").id
maintainer_role_id = Repo.get_by!(Role, name: "maintainer").id
developer_role_id = Repo.get_by!(Role, name: "developer").id
read_role_id = Repo.get_by!(Role, name: "read").id

perm_manage_id = Repo.get_by!(Permission, name: "manage_all").id
perm_system_admin_id = Repo.get_by!(Permission, name: "system:admin").id
perm_repo_delete_id = Repo.get_by!(Permission, name: "repo:delete").id
perm_repo_admin_id = Repo.get_by!(Permission, name: "repo:admin").id
perm_repo_maintain_id = Repo.get_by!(Permission, name: "repo:maintain").id
perm_repo_read_id = Repo.get_by!(Permission, name: "repo:read").id
perm_repo_write_id = Repo.get_by!(Permission, name: "repo:write").id

# Admin role permissions (system scope)
_ =
  Repo.insert(
    %RolePermission{role_id: admin_role_id, permission_id: perm_manage_id},
    on_conflict: :nothing,
    conflict_target: [:role_id, :permission_id]
  )

_ =
  Repo.insert(
    %RolePermission{role_id: admin_role_id, permission_id: perm_system_admin_id},
    on_conflict: :nothing,
    conflict_target: [:role_id, :permission_id]
  )

# Owner role permissions (repo scope)
for perm_id <- [perm_repo_delete_id, perm_repo_admin_id, perm_repo_maintain_id, perm_repo_write_id, perm_repo_read_id] do
  _ =
    Repo.insert(
      %RolePermission{role_id: owner_role_id, permission_id: perm_id},
      on_conflict: :nothing,
      conflict_target: [:role_id, :permission_id]
    )
end

# Maintainer role permissions (repo scope)
for perm_id <- [perm_repo_maintain_id, perm_repo_write_id, perm_repo_read_id] do
  _ =
    Repo.insert(
      %RolePermission{role_id: maintainer_role_id, permission_id: perm_id},
      on_conflict: :nothing,
      conflict_target: [:role_id, :permission_id]
    )
end

# Developer role permissions (repo scope)
for perm_id <- [perm_repo_write_id, perm_repo_read_id] do
  _ =
    Repo.insert(
      %RolePermission{role_id: developer_role_id, permission_id: perm_id},
      on_conflict: :nothing,
      conflict_target: [:role_id, :permission_id]
    )
end

# Read role permissions (repo scope)
_ =
  Repo.insert(
    %RolePermission{role_id: read_role_id, permission_id: perm_repo_read_id},
    on_conflict: :nothing,
    conflict_target: [:role_id, :permission_id]
  )

if System.get_env("SEED_ADMIN") == "true" do
  email = System.fetch_env!("SEED_ADMIN_EMAIL")
  password = System.fetch_env!("SEED_ADMIN_PASSWORD")
  first_name = System.fetch_env!("SEED_ADMIN_FIRST_NAME")
  last_name = System.fetch_env!("SEED_ADMIN_LAST_NAME")
  username = System.fetch_env!("SEED_ADMIN_USERNAME")

  {:ok, user} =
    case Accounts.get_user_by_email(email) || Accounts.get_user_by_username(username) do
      nil ->
        Accounts.create_user(%{
          first_name: first_name,
          last_name: last_name,
          username: username,
          email: email,
          password: password
        })

      u ->
        {:ok, u}
    end

  IO.puts("Seeded admin user: #{user.email}")

  _ =
    Repo.insert(
      %UserRole{
        user_id: user.id,
        role_id: admin_role_id,
        scope_type: "system",
        scope_id: nil,
        granted_at: DateTime.utc_now()
      },
      on_conflict: :nothing,
      conflict_target: [:user_id, :role_id, :scope_type, :scope_id]
    )
else
  IO.puts("Skipping admin user creation (SEED_ADMIN not set).")
end
