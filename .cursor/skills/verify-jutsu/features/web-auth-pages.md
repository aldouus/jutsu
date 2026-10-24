# Web auth pages

Login, register, forgot, reset, and verify pages in a browser against the local API.

## Sub-features

- `login` `/login` — [Sign in](./sign-in.md).
- `register` `/register` — [Sign up](./sign-up.md).
- `forgot` `/forgot-password` — [Forgot and reset password](./forgot-reset-password.md).
- `reset` `/reset-password?token=`.
- `verify` `/verify-email?token=`.
- `2fa-form` / `passkey-form` on the login panel.

## How to get to it (user POV)

- Direct routes under `apps/web/app/(auth)/`. Bottom-bar sign-in on `/`.

## Driving it with browser.mjs

Preconditions:

- Doctor green. API and web from this launch.

- **Login.** `goto /login`. Heading `Welcome back`. Fill `Email` / `Password`. `Sign in`. Land on `/`.
- **Register.** `goto /register`. Heading `Create an account`. Fill `Name`, `Username`, `Email`, `Password`. `Create account`.
- **Forgot.** `goto /forgot-password`. Send reset for a known email. Mailbox has a link.
- **Reset / verify.** Follow mailbox tokens to `/reset-password?token=` and `/verify-email?token=`.
- **Proof.** `/tmp/jutsu-verify/evidence/web-auth-pages/` (each page snapshot).

## Gotchas

- Each page is its own entry point. A working login does not prove register/forgot/reset/verify.
- 2FA and passkey buttons on login are not those features unless the ceremony completes ([auth-2fa](./auth-2fa.md), [auth-passkey](./auth-passkey.md)).
