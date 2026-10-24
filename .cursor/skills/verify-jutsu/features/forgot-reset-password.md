# Forgot and reset password

A logged-out user requests a reset mail and sets a new password from the token link.

## Sub-features

- `forgot-page` shows `Reset your password` and an `Email` field.
- `forgot-send` submits `Send reset link`.
- `reset-page` accepts `New password` and `Confirm password` at `/reset-password?token=`.
- `reset-missing-token` offers `Request a new reset link`.

## How to get to it (user POV)

- From `/login`, choose `Forgot your password?`.
- Open `/forgot-password`.
- Follow the link in the local mailbox to `/reset-password?token=`.

## Driving it with browser.mjs

Preconditions:

- Doctor is green.
- Seed admin exists.

- **Request.** `goto /forgot-password`. `fill --label Email --value admin@example.com`. `click --role button --name "Send reset link"`.
- **Mailbox.** Open `http://127.0.0.1:4000/dev/mailbox` with curl (`api.sh mailbox`) and copy the reset URL. This is the production-boundary adapter, not live SMTP.
- **Reset.** `goto /reset-password?token=<token>`. Fill `New password` and `Confirm password` with a strong value. `click --role button --name "Reset password"`.
- **Second view.** Sign in with the new password. The old password fails.
- **Proof.** `/tmp/jutsu-verify/evidence/forgot-reset-password/` plus the mailbox HTML.

## Gotchas

- Live SMTP is unproven. Only the Swoosh local adapter is in play.
- After a successful reset, later journeys that assume the seed password will fail until you reseed (`mix ecto.reset` with `SEED_ADMIN=true`) or restore the password.
- Missing token stays on an error state; do not treat that as a successful reset.
- Request enumerates whether the email exists ([T-86](https://linear.app/dous/issue/T-86/password-reset-reveals-whether-an-email-exists)). Drive: [auth-password-reset](./auth-password-reset.md) existing vs missing email bodies.
