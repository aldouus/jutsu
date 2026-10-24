# Auth password reset

Request a reset and execute it using the token from the dev mailbox.

## Sub-features

- `request` `POST /api/auth/password/reset/request` with `{"email":"..."}`.
- `mailbox` token appears in `/dev/mailbox`.
- `execute` `POST /api/auth/password/reset` with token + new password.
- `login-new` old password 401s; new password 200s.

## How to get to it (user POV)

- `/forgot-password` then `/reset-password?token=` (see [Forgot and reset password](./forgot-reset-password.md)).

## Driving it with api.sh

Preconditions:

- Seed admin exists. Use a throwaway user if you must keep the seed password for later journeys.

- **Request existing.**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - -X POST http://127.0.0.1:4000/api/auth/password/reset/request \
    -H "content-type: application/json" \
    -d '{"email":"admin@example.com"}'
  ```
- **Request missing.** Same POST with `nobody@example.invalid`. Compare bodies.
- **Mailbox.** `api.sh mailbox` and extract the token. Live SMTP is unproven.
- **Execute.** POST `/api/auth/password/reset` with `{"token":"...","password":"JutsuReset-verify-3mNp"}`. Then `api.sh login` with the new password.
- **Proof.** `/tmp/jutsu-verify/evidence/auth-password-reset/`.

## Gotchas

- Needs secret for live SMTP. Closest stub is the Swoosh local mailbox ([mailbox](./mailbox.md)).
- Request enumerates accounts ([T-86](https://linear.app/dous/issue/T-86/password-reset-reveals-whether-an-email-exists)): existing vs missing emails return different messages. That comparison is the expose. Do not treat a single 200 on the seed email as a private request.
- After reset, restore the seed password or reseed before other journeys.
