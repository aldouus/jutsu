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

# Idempotent upserts
upsert = fn changeset_fun, struct_mod, attrs, unique_fields ->
  struct_mod
  |> struct()
  |> changeset_fun.(attrs)
  |> Repo.insert(
    on_conflict: {:replace_all_except, [:id, :inserted_at]},
    conflict_target: unique_fields
  )
end

# Create default roles
{:ok, admin_role} =
  upsert.(
    fn r, a -> Role.changeset(r, a) end,
    Role,
    %{name: "admin", scope: "global", description: "Administrator"},
    :name
  )

{:ok, maint_role} =
  upsert.(
    fn r, a -> Role.changeset(r, a) end,
    Role,
    %{name: "maintainer", scope: "repo", description: "Repo maintainer"},
    :name
  )

# Create sample permissions
{:ok, perm_manage} =
  upsert.(
    fn p, a -> Permission.changeset(p, a) end,
    Permission,
    %{name: "manage_all", description: "Full access"},
    :name
  )

{:ok, _rp} =
  Repo.insert(%RolePermission{role_id: admin_role.id, permission_id: perm_manage.id},
    on_conflict: :nothing,
    conflict_target: [:role_id, :permission_id]
  )

# Create a sample user
{:ok, user} =
  case Accounts.get_user_by_email("admin@example.com") do
    nil ->
      Accounts.create_user(%{
        first_name: "Admin",
        last_name: "User",
        username: "admin",
        email: "admin@example.com",
        password: "password123"
      })

    u ->
      {:ok, u}
  end

IO.puts("Seeded admin user: #{user.email}")
