# Profile settings

`/settings/profile` edits name, username, avatar, emails, and private-contribution visibility.

## Sub-features

- `profile-names` edits `First Name`, `Last Name`, `Username` and `Save Changes`.
- `profile-avatar` uses `Upload` / `Remove` on a hidden `input[type=file]`.
- `profile-emails` lists addresses with `Primary` / `Verified` / `Unverified` and `Add`.
- `profile-private` toggles `Show private contributions`.
- `profile-logout` has `Log out`.

## How to get to it (user POV)

- Avatar menu → `Settings`.
- Own profile → `Settings`.
- Open `/settings/profile`.

## Driving it with browser.mjs

Preconditions:

- Signed in as admin.

- **Open.** `goto /settings/profile`. Heading `Profile Settings`.
- **Edit name.** Fill `First Name` / `Last Name`, `click --role button --name "Save Changes"`. Re-open the page and assert the saved values.
- **Email list.** The seed address is visible. Adding another email uses placeholder `Add another email address` and `Add`.
- **Proof.** `/tmp/jutsu-verify/evidence/profile-settings/`.

## Gotchas

- Avatar upload talks to MinIO/R2 (`localhost:9000`). Without that store, `Upload` fails. Record the failure; do not skip to a mocked URL.
- `/settings/*` is a protected prefix. Logged-out visits should end at login.
- Security subsections (2FA, passkeys, SSH) have their own feature files.
