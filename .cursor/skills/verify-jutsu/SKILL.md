---
name: verify-jutsu
description: Drive Jutsu's web UI (Next.js on :3000) and API/Git surfaces against a local Phoenix API, Postgres, and Redis. Use when proving a user path, reproducing a bug, or capturing evidence after a change.
---

# Verify Jutsu

Primary surface is the web app at `http://127.0.0.1:3000`. Cover the API with curl where it is the real surface (Connect RPC, git over HTTP/SSH). Ports `3000`, `4000`, `4001`, `2222`, and `9317` are shared: refuse to drive an instance this run did not launch.

Helpers live in `.cursor/skills/verify-jutsu/scripts/` and are executable.

## Launch

From the repo root:

```bash
bash .cursor/skills/verify-jutsu/scripts/launch.sh
```

This starts Postgres/Redis if needed (`bash .cursor/start.sh`), copies `apps/api/.env.example` when `.env` is missing, generates `priv/cert` with `mix phx.gen.cert` if those gitignored files are absent (dev HTTPS in `config/dev.exs` requires them), runs the repo seeds (`mix ecto.create`, `mix ecto.migrate`, `mix run priv/repo/seeds.exs` with `SEED_ADMIN=true`), starts `mix phx.server` and `bun dev`, then starts the Playwright harness.

Ready means all of these are true, not just that a process answers:

- `GET http://127.0.0.1:4000/api/health` body contains `Jutsu API is LIVE`
- `GET http://127.0.0.1:3000/login` returns HTML
- `GET http://127.0.0.1:9317/health` is ok
- Seed login `POST /api/auth/login` with `admin@example.com` / `JutsuAdmin-verify-9xKq` works (doctor checks this)

Launch prints `ready: web http://127.0.0.1:3000 ...`. State and logs: `/tmp/jutsu-verify/run`. Evidence: `/tmp/jutsu-verify/evidence`.

Teardown:

```bash
bash .cursor/skills/verify-jutsu/scripts/cleanup.sh
```

Override the run root with `JUTSU_VERIFY_ROOT` if you must isolate. Two instances cannot share the default ports.

## Doctor

Read-only. Run first whenever anything looks off:

```bash
bash .cursor/skills/verify-jutsu/scripts/doctor.sh
```

Checks: launch marker, our PIDs, port ownership, `/api/health`, `/api/health/ping`, `/login`, browser harness, Postgres, Redis, seed admin login. Exit 0 means the instance is worth driving.

## Drive

Drive the live web app or API. Product coverage lives in Linear, not in this repo.

Web (Playwright, persistent context):

```bash
bun .cursor/skills/verify-jutsu/scripts/browser.mjs goto /login
bun .cursor/skills/verify-jutsu/scripts/browser.mjs fill --label Email --value admin@example.com
bun .cursor/skills/verify-jutsu/scripts/browser.mjs fill --label Password --value JutsuAdmin-verify-9xKq
bun .cursor/skills/verify-jutsu/scripts/browser.mjs click --role button --name "Sign in"
bun .cursor/skills/verify-jutsu/scripts/browser.mjs wait --url "**/"
bun .cursor/skills/verify-jutsu/scripts/browser.mjs snapshot --path /tmp/jutsu-verify/evidence/sign-in/home.aria.txt
bun .cursor/skills/verify-jutsu/scripts/browser.mjs screenshot --path /tmp/jutsu-verify/evidence/sign-in/home.png
```

Flags: `--role` + `--name`, `--label`, `--placeholder`, `--text`, `--path`, `--value`, `--key`, `--url`, `--ms`.

API / git (curl):

```bash
bash .cursor/skills/verify-jutsu/scripts/api.sh health
bash .cursor/skills/verify-jutsu/scripts/api.sh login
bash .cursor/skills/verify-jutsu/scripts/api.sh me
bash .cursor/skills/verify-jutsu/scripts/api.sh create-repo verify-demo public
bash .cursor/skills/verify-jutsu/scripts/api.sh git-refs admin verify-demo
bash .cursor/skills/verify-jutsu/scripts/api.sh connect-ping
```

Stable web handles from this repo (no `data-testid`):

- Headings: `Welcome back`, `Create an account`, `Public Repositories`, `Profile Settings`, `Appearance`
- Fields: labels `Email`, `Password`, `Username`, `Name`; placeholders `Repository name`, `Description (optional)`, `Issue title`, `Pull request title`
- Buttons: `Sign in`, `Sign up`, `Create account`, `New repository`, `Create repository`, `Star` / `Starred`
- Repo tabs: `Code`, `PRs`, `Issues`, `Changes`, `Actions`, `Settings`
- Avatar menu: `Profile`, `Settings`, `Log out`

Seed user: `admin@example.com` / `JutsuAdmin-verify-9xKq` / `admin`. Launch rewrites `SEED_ADMIN_PASSWORD` because `apps/api/.env.example` uses `password123`, which zxcvbn rejects (`This is a very common password`). New registrations must also pass zxcvbn score ≥ 2.

## Evidence

Write proofs under `/tmp/jutsu-verify/evidence/`. Cleanup must not delete that tree.

Proof standards:

- Exercise the real user path (browser for UI, curl/git for API and git). Do not call internal setters or test-only endpoints.
- Capture the action and the resulting state (screenshot or transcript plus a second read: reopen the page, `GET` the resource, or `git ls-remote`).
- Verify side effects: DB/API payload, git refs, mailbox HTML, created files under `apps/api/priv/jj/repos`.
- Mocks only at an existing production boundary. Those stay unproven live:
  - Email: Swoosh local adapter / `/dev/mailbox` (SMTP is off unless `SMTP_HOST` is set)
  - GitHub import: real `POST /api/repositories/import` enqueues Oban; live GitHub is not required and is not proven
  - Avatars: MinIO/R2 (`localhost:9000`); upload is unproven without that store
  - Sentry: client config only
  - Passkeys / WebAuthn: needs a real authenticator; headless Chromium has none
  - Actions runners: Connect RPC ping is local; a registered `act_runner` is not seeded

## Cleanup

```bash
bash .cursor/skills/verify-jutsu/scripts/cleanup.sh
```

Kills only the PIDs this run recorded (`api.pid`, `web.pid`, `browser.pid`). Never `pkill -f mix` / `pkill -f bun`. Leaves `/tmp/jutsu-verify/evidence`. Does not stop the machine Postgres/Redis daemons started by `.cursor/start.sh`.

## Helpers

| Command | Purpose |
| --- | --- |
| `bash .cursor/skills/verify-jutsu/scripts/launch.sh` | Start api + web + browser harness |
| `bash .cursor/skills/verify-jutsu/scripts/doctor.sh` | Read-only health |
| `bun .cursor/skills/verify-jutsu/scripts/browser.mjs <op> [flags]` | Drive the web UI |
| `bash .cursor/skills/verify-jutsu/scripts/api.sh <cmd>` | Drive API / git HTTP |
| `bash .cursor/skills/verify-jutsu/scripts/cleanup.sh` | Stop what launch started |

## Gotchas

- Ports `3000`, `4000`, and `9317` are shared. Doctor must be exit 0 before you drive. Do not attach to a stack this run did not launch.
- Seed password is `JutsuAdmin-verify-9xKq`. `.env.example`'s `password123` fails zxcvbn; launch rewrites it.
- Dev HTTPS needs `apps/api/priv/cert/selfsigned*.pem`. Launch runs `mix phx.gen.cert` when those files are missing.
- Cleanup kills only recorded PIDs. Evidence under `/tmp/jutsu-verify/evidence` must still be there after cleanup. Postgres and Redis from `.cursor/start.sh` stay up.
