# Security SSH keys

Profile security adds and lists SSH public keys used for git-over-SSH.

## Sub-features

- `ssh-add` opens `Add SSH key` with `#ssh-public-key` and `#ssh-key-name`.
- `ssh-submit` saves via `Add key`.
- `ssh-list` shows stored keys.
- `ssh-delete` removes a key.

## How to get to it (user POV)

- `/settings/profile` → `Add SSH key`.

## Driving it with browser.mjs

Preconditions:

- Signed in as admin.
- A unique key comment, e.g. `verify-jutsu`.

- **Open.** `goto /settings/profile`.
- **Add.** `click --role button --name "Add SSH key"`. Fill `#ssh-public-key` with an `ssh-ed25519` public key and `#ssh-key-name` with `verify-key`. `click --role button --name "Add key"`.
- **Second view.** The list shows `verify-key`. `GET /api/auth/ssh-keys` returns it.
- **Proof.** `/tmp/jutsu-verify/evidence/security-ssh-keys/` plus the API body.

## Gotchas

- Private keys are not accepted. Paste the `.pub` line only.
- Git SSH is a separate feature and needs this key plus `ssh -p 2222`.
