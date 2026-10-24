# Auth logout revocation

Logout and revoke must make the previous access token fail, including when Redis is down.

## Sub-features

- `logout` `POST /api/auth/logout` with the current bearer.
- `revoke` `POST /api/auth/revoke`.
- `post-logout-me` `GET /api/auth/me` with the old token is 401.
- `redis-down` revocation still rejects the token if Redis is unreachable (must not fail open).

## How to get to it (user POV)

- Avatar menu `Log out` on the web app. API clients call logout/revoke.

## Driving it with api.sh

Preconditions:

- `api.sh login`. Copy the access token aside.

- **Logout.**
  ```bash
  TOKEN=$(cat /tmp/jutsu-verify/run/access.token)
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - -X POST http://127.0.0.1:4000/api/auth/logout \
    -H "Authorization: Bearer ${TOKEN}"
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - http://127.0.0.1:4000/api/auth/me \
    -H "Authorization: Bearer ${TOKEN}"
  ```
  Second call must be 401.
- **Redis-down.** After a fresh login, stop Redis (`redis-cli shutdown nosave` is not allowed on the shared daemon — use `REDIS_URL` pointing at a dead port on a throwaway API only). POST logout, then GET `/api/auth/me` with the same token. Expect 401, not 200.
- **Proof.** `/tmp/jutsu-verify/evidence/auth-logout-revocation/`.

## Gotchas

- Token revocation fails open on Redis errors ([T-85](https://linear.app/dous/issue/T-85/token-revocation-fails-open-and-live-secrets-are-committed)). The redis-down drive is the expose: `/api/auth/me` still 200s. Do not skip that drive and call logout proven from a healthy Redis only.
- Live Sentry DSNs committed in web/api config are the other half of T-85; they are not this journey.
- Do not stop the shared verify Redis used by other features on this run.
