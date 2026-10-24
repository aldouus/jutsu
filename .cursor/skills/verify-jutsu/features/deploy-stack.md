# Deploy stack

Docker Compose + Caddy boot with the documented env.

## Sub-features

- `compose` `infra/docker-compose.yml` (api, web, postgres, redis, caddy).
- `caddy` `infra/caddy/Caddyfile`.
- `env` `.env` / `POSTGRES_PASSWORD` / `JWT_SECRET` on web.
- `deploy-workflow` `.github/workflows/deploy.yml` (build + ssh; no test/lint).

## How to get to it (user POV)

- Operator path: copy env, `docker compose up` from `infra/`. Not the Cloud Agent verify loop (this skill installs Postgres/Redis on the VM instead).

## Driving it with api.sh

Preconditions:

- Needs secret: compose `.env` with `POSTGRES_PASSWORD`, image registry creds if pulling `ghcr.io/aldouus/jutsu/*`, and a `JWT_SECRET` on **both** api and web. Closest stub on this VM: `test -f infra/docker-compose.yml && test -f infra/caddy/Caddyfile` and read that web service env does not pass `JWT_SECRET`.

- **Config.** `grep JWT_SECRET infra/docker-compose.yml`. Web must receive the same secret as api.
- **Boot (only if secrets exist).** `docker compose -f infra/docker-compose.yml up -d` then `curl https://$DOMAIN/api/health` through Caddy.
- **Deploy workflow.** Open `.github/workflows/deploy.yml`. Confirm it does not run `mix test` / `bun lint`.
- **Proof.** `/tmp/jutsu-verify/evidence/deploy-stack/`.

## Gotchas

- Needs secret: compose env. Do not start compose against this verify instance's ports (3000/4000 clash).
- Web gets no `JWT_SECRET` in compose (`infra/docker-compose.yml`). Combined with [T-71](https://linear.app/dous/issue/T-71/jwt-tokens-are-signed-with-the-public-default-secret).
- Fresh checkout cannot boot from the docs without generating `priv/cert` ([T-84](https://linear.app/dous/issue/T-84/a-fresh-checkout-cannot-boot-from-the-docs)). Launch in this skill runs `mix phx.gen.cert`; compose/docs do not.
- Hex advisories on the lockfile are [T-82](https://linear.app/dous/issue/T-82/locked-hex-deps-have-high-advisories), not a compose boot.
