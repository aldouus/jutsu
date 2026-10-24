# Auth refresh rotation

`POST /api/auth/refresh` should accept only a `typ=refresh` token, rotate it, and reject that token on API and git bearer paths.

## Sub-features

- `refresh-rotate` exchanges a refresh token for a new access + refresh pair.
- `refresh-typ` rejects `typ=access` at `/api/auth/refresh`.
- `refresh-not-bearer` a refresh token must not work as `Authorization: Bearer` on `/api/auth/me` or git HTTP.

## How to get to it (user POV)

- Session keep-alive after the 15-minute access token expires. The web proxy posts the refresh cookie to `/api/auth/refresh`.

## Driving it with api.sh

Preconditions:

- `api.sh login`. `login.json` has `access_token` and `refresh_token`.

- **Rotate.**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - -X POST http://127.0.0.1:4000/api/auth/refresh \
    -H "content-type: application/json" \
    -d "{\"refresh_token\":\"$(python3 -c 'import json; print(json.load(open("/tmp/jutsu-verify/run/login.json"))["refresh_token"])')\"}"
  ```
  Expect 200 and a new pair. The old refresh must then fail a second rotate.
- **Access rejected at refresh.** POST the `access_token` to `/api/auth/refresh`. Expect 401.
- **Refresh as bearer.**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - http://127.0.0.1:4000/api/auth/me \
    -H "Authorization: Bearer $(python3 -c 'import json; print(json.load(open("/tmp/jutsu-verify/run/login.json"))["refresh_token"])')"
  ```
  Expect 401. Repeat as git extraHeader on `git ls-remote`. Expect 401.
- **Proof.** `/tmp/jutsu-verify/evidence/auth-refresh-rotation/` (status lines + bodies).

## Gotchas

- Today a refresh token is accepted as API and git bearer ([T-73](https://linear.app/dous/issue/T-73/refresh-tokens-work-as-api-and-git-bearer-tokens)). The bearer drive above is the expose: `/api/auth/me` returns 200 with the refresh token. Keep that journey; do not call `/api/auth/me` with the access token and mark rotation proven.
- `Guardian.resource_from_claims/1` does not check `typ`.
