# Health

The API exposes liveness at `/api/health` and `/api/health/ping`. This is the real operational surface for doctor.

## Sub-features

- `health-live` returns JSON with `Jutsu API is LIVE`.
- `health-ping` returns `{ "message": "pong" }`.
- Neither probe checks Postgres or Redis.

## How to get to it (user POV)

- `GET /api/health` and `GET /api/health/ping` (no UI).

## Driving it with api.sh

Preconditions:

- API process from launch is up.

- **Live.** `bash .cursor/skills/verify-jutsu/scripts/api.sh health` prints `Jutsu API is LIVE`.
- **Ping.** `bash .cursor/skills/verify-jutsu/scripts/api.sh ping` prints `pong`.
- **Proof.** Save both bodies under `/tmp/jutsu-verify/evidence/health/`.

## Gotchas

- A 200 here can happen while seeds are still running. Launch waits for a usable seed login; doctor is the check that combines health + seed.
- These routes do not prove the web app.
