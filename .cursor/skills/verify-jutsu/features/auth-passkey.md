# Auth passkey

WebAuthn register and login with a virtual authenticator.

## Sub-features

- `register-options` / `register-verify` `POST /api/auth/passkeys/register/{options,verify}`.
- `list` `GET /api/auth/passkeys`.
- `authenticate-options` / `authenticate-verify` `POST /api/auth/passkeys/authenticate/{options,verify}`.
- `login-tokens` authenticate-verify returns access/refresh.

## How to get to it (user POV)

- `/settings/profile` passkey list, then `/login` → `Use a passkey` (see [Security passkeys](./security-passkeys.md), [Passkey login](./passkey-login.md)).

## Driving it with browser.mjs

Preconditions:

- Needs secret: a WebAuthn authenticator. Playwright can attach a virtual authenticator (`WebAuthn.addVirtualAuthenticator`) — that is the closest local stand-in, not a production key. Headless Chromium as shipped in this skill has none attached.

- **Register.** Sign in. `goto /settings/profile`. Start add-passkey. Complete the ceremony with the virtual authenticator. `GET /api/auth/passkeys` is non-empty.
- **Login.** Log out. `goto /login`. `click --role button --name "Use a passkey"`. Complete assertion. Land on `/` with avatar.
- **API-only stub without authenticator.** `GET /api/auth/passkeys` after login returns `{"passkeys":[]}`. That is list-only, not a proven ceremony.
- **Proof.** `/tmp/jutsu-verify/evidence/auth-passkey/`.

## Gotchas

- Needs secret: virtual or hardware authenticator. Do not mark the empty list as a working register+login.
- Authenticate-verify mints tokens without a TOTP check ([T-78](https://linear.app/dous/issue/T-78/git-basic-auth-and-passkey-login-skip-2fa)). After [auth-2fa](./auth-2fa.md) is enabled, passkey login must still challenge; it does not. RP id defaults to localhost.
- A screenshot of the `Use a passkey` button is not a completed ceremony.
