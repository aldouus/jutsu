# Security passkeys

A signed-in user registers, names, and deletes passkeys from profile security.

## Sub-features

- `passkey-add` starts `Add passkey` and runs the WebAuthn create ceremony.
- `passkey-name` uses placeholder `Name this passkey (e.g. MacBook Touch ID)` with `Save` or `Skip`.
- `passkey-list` lists existing credentials.
- `passkey-delete` removes a listed passkey.

## How to get to it (user POV)

- `/settings/profile` → `Add passkey`.

## Driving it with browser.mjs

Preconditions:

- Signed in.
- A WebAuthn authenticator is available. This skill's headless Chromium does not provide one.

- **Open profile.** `goto /settings/profile`.
- **Add.** `click --role button --name "Add passkey"`. Complete the ceremony. Name it and `Save`.
- **Second view.** The list contains the new name. `GET /api/auth/passkeys` with a bearer token matches.
- **Proof.** `/tmp/jutsu-verify/evidence/security-passkeys/`.

## Gotchas

- Headless Chromium cannot complete registration. The journey fails at the authenticator prompt. Do not mark this verified via the password form.
- `rp_origin` is `http://localhost:3000`. `127.0.0.1` is a different origin.
