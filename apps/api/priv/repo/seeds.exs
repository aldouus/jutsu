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

{:ok, admin_role} =
  upsert.(
    fn r, a -> Role.changeset(r, a) end,
    Role,
    %{name: "admin", scope: "system", description: "Administrator"},
    :name
  )

{:ok, _maint_role} =
  upsert.(
    fn r, a -> Role.changeset(r, a) end,
    Role,
    %{name: "maintainer", scope: "repo", description: "Repo maintainer"},
    :name
  )

{:ok, _perm_manage} =
  upsert.(
    fn p, a -> Permission.changeset(p, a) end,
    Permission,
    %{name: "manage_all", description: "Full access"},
    :name
  )

admin_role_id = Repo.get_by!(Role, name: "admin").id
perm_manage_id = Repo.get_by!(Permission, name: "manage_all").id

_ =
  Repo.insert(
    %RolePermission{role_id: admin_role_id, permission_id: perm_manage_id},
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
    case Accounts.get_user_by_email(email) do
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
