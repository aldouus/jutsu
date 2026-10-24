# RBAC admin-only

Every roles / permissions / role_permissions / user_roles mutation is 403 for a non-admin.

## Sub-features

- `roles` `POST|PATCH|DELETE /api/roles`.
- `permissions` `POST|PATCH|DELETE /api/permissions`.
- `role-permissions` `POST|PATCH|DELETE /api/role_permissions`.
- `user-roles` `POST|PATCH|DELETE /api/user_roles`.
- `self-grant` a fresh user must not attach the system `admin` role to themselves.

## How to get to it (user POV)

- API only. There is no RBAC web UI ([teams-ui](./teams-ui.md)).

## Driving it with api.sh

Preconditions:

- Register a non-admin (`api.sh register` with a unique username). Login as that user. Do not use the seed admin for the deny path.

- **List roles.** `GET /api/roles` — record whether it is open.
- **Self-grant (expose).**
  ```bash
  ADMIN_ROLE=$(python3 -c 'import json,sys; roles=json.load(sys.stdin); print(next(r["id"] for r in roles if r.get("name")=="admin"))')
  # roles may be wrapped
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - -X POST http://127.0.0.1:4000/api/user_roles \
    -H "Authorization: Bearer $(cat /tmp/jutsu-verify/run/access.token)" \
    -H "content-type: application/json" \
    -d "{\"scope_type\":\"system\",\"granted_at\":\"$(date -u +%Y-%m-%dT%H:%M:%SZ)\",\"user_id\":\"<self>\",\"role_id\":\"<admin-role-id>\"}"
  ```
  Expect 403. Then `GET /api/users` (admin-gated) must stay 403.
- **Other mutations.** POST `/api/roles` `{"name":"verify-role","scope":"system"}` and POST `/api/role_permissions` as the same user. Expect 403 and no new rows (`GET` list unchanged).
- **Proof.** `/tmp/jutsu-verify/evidence/rbac-admin-only/`.

## Gotchas

- Any user can grant themselves system admin ([T-66](https://linear.app/dous/issue/T-66/any-user-can-grant-themselves-system-admin)). The self-grant drive is the expose: `POST /api/user_roles` returns 201, then `GET /api/users` returns 200. Roles and role_permissions also lack an admin plug. Keep that journey. A 403 on `/api/permissions` (which is gated) is not proof for the others.
- Do not run this as the seed admin and call it a deny.
