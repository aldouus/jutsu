# Dev mailbox

In development, Swoosh stores mail locally and serves it at `/dev/mailbox`.

## Sub-features

- `mailbox-ui` `GET /dev/mailbox` lists captured messages.
- `mailbox-adapter` is `Swoosh.Adapters.Local` unless `SMTP_HOST` is set.

## How to get to it (user POV)

- Open `http://127.0.0.1:4000/dev/mailbox` after register, add-email, or forgot-password.

## Driving it with api.sh

Preconditions:

- API launched with `dev_routes: true` (dev env).
- A mail-producing action has run.

- **List.** `bash .cursor/skills/verify-jutsu/scripts/api.sh mailbox` (or `curl` the HTML).
- **Extract** a verify/reset link and feed it to the matching web feature.
- **Proof.** Saved HTML under `/tmp/jutsu-verify/evidence/mailbox/`.

## Gotchas

- This is the production boundary for email. Live SMTP is unproven.
- The git catch-all is below `/dev` on purpose. If mailbox 404s, the API is not running with `dev_routes`.
- Reset-request enumeration is [T-86](https://linear.app/dous/issue/T-86/password-reset-reveals-whether-an-email-exists) / [auth-password-reset](./auth-password-reset.md).
