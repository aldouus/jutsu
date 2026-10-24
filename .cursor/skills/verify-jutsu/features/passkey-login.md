# Passkey login

Passkey login uses WebAuthn from the sign-in form (`Sign in with passkey` / `Use a passkey`).

## Sub-features

- `passkey-start` requests authentication options from `/api/auth/passkeys/authenticate/options`.
- `passkey-assert` completes the browser ceremony and verifies the assertion.
- `passkey-cancel` surfaces a cancelled ceremony without creating a session.

## How to get to it (user POV)

- On `/login`, choose `Sign in with passkey`.
- On the 2FA step, choose `Use a passkey`.
- In the bottom-bar login panel, choose `Passkey`.

## Driving it with browser.mjs

Preconditions:

- Doctor is green.
- A passkey is already registered for the user (see [Security passkeys](./security-passkeys.md)).
- The browser profile has a WebAuthn authenticator. Headless Chromium launched by this skill does not.

- **Open login.** `goto /login`.
- **Start ceremony.** `click --role button --name "Sign in with passkey"`.
- **Complete assertion** with the platform authenticator. The app navigates to `/`.
- **Proof.** Session avatar plus `api.sh me`. If the ceremony cannot start, capture the toast and the console error.

## Gotchas

- Passkey login mints tokens without a TOTP check ([T-78](https://linear.app/dous/issue/T-78/git-basic-auth-and-passkey-login-skip-2fa)). Drive: [auth-passkey](./auth-passkey.md).

- Headless Chromium in this harness has no authenticator. The journey fails at the WebAuthn prompt. Record that failure here; do not replace it with password login and call passkeys verified.
- `rp_id` / `rp_origin` are `localhost` / `http://localhost:3000`. Driving `127.0.0.1` can break WebAuthn even with an authenticator.
