# Jutsu

Self-hosted Git/Jujutsu host. `apps/api` is Phoenix on `:4000`. `apps/web` is Next.js on `:3000`. Postgres and Redis are required. Seed data lives in `apps/api/priv/repo/seeds.exs`.

## Commands

Web (`apps/web`):

- Run: `bun dev`
- Build: `bun build`
- Lint: `bun lint` (`biome check`)
- Format: `bun format`
- Types: `bunx tsc --noEmit`

API (`apps/api`):

- Setup: `mix setup` (deps + create/migrate/seed)
- Run: `mix phx.server`
- Format: `mix format` and `mix format --check-formatted`
- Compile: `mix compile`
- Test: `mix test`
- OpenAPI: `mix oas`

There is no Credo or Dialyzer task.

## Proof

Drive the real app with `.cursor/skills/verify-jutsu/SKILL.md`. Do not treat a green compile as proof of a user path.

## Notes

- JWT secrets on web and API must match. Dev default is `dev_secret_change_me`. Copy `apps/api/.env.example` only if you also set the same `JWT_SECRET` on the web process.
- Seed admin (when `SEED_ADMIN=true`): `admin@example.com` / a zxcvbn-passing password. `.env.example`'s `password123` is rejected as too common; verify-jutsu uses `JutsuAdmin-verify-9xKq`.
- Dev mail is Swoosh local at `http://localhost:4000/dev/mailbox`. GitHub, SMTP, Sentry, and R2/MinIO stay behind those adapters.
- Architecture notes: `apps/api/CLAUDE.md`, `apps/web/CLAUDE.md`.
