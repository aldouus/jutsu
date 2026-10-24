# Jutsu verification map

This directory is the maintained source for verifying Jutsu. Read this index, then the matching feature file.

## Baseline preconditions

- Launch with `bash .cursor/skills/verify-jutsu/scripts/launch.sh`.
- Run `bash .cursor/skills/verify-jutsu/scripts/doctor.sh` and require exit 0.
- Web is `http://127.0.0.1:3000`. API is `http://127.0.0.1:4000`.
- Seed admin exists: `admin@example.com` / `JutsuAdmin-verify-9xKq` / username `admin`. `.env.example`'s `password123` is rejected by zxcvbn.
- Seeds create RBAC roles and the admin user. They do not create repositories, issues, or teams.
- Never drive an instance this run did not start. Ports 3000/4000/9317 are shared.
- Evidence goes to `/tmp/jutsu-verify/evidence/<feature>/`.

## Driving conventions

- Start from the baseline unless a feature lists extra preconditions.
- Prefer labels, placeholders, button names, and headings from this repo.
- Browser commands go through `bun .cursor/skills/verify-jutsu/scripts/browser.mjs`.
- API/git commands go through `bash .cursor/skills/verify-jutsu/scripts/api.sh`.
- Restore mutated fixtures after a journey. Keep proof artifacts.

## Proof and skip reporting

- Capture the user action and the resulting state.
- UI proof: ARIA snapshot plus screenshot with Jutsu identity visible.
- API/git proof: command, status, body, and a second read.
- Record the feature ID and entry point on every artifact.
- If a journey fails, keep the journey and put the reason in that feature's Gotchas.
- Do not report a skipped entry point as verified through a different path.

## Features

Web (primary surface):

- [Explore home](./explore-home.md)
- [Sign in](./sign-in.md)
- [Sign up](./sign-up.md)
- [Forgot and reset password](./forgot-reset-password.md)
- [Email verification](./email-verification.md)
- [Passkey login](./passkey-login.md)
- [TOTP login](./totp-login.md)
- [User profile](./user-profile.md)
- [Profile settings](./profile-settings.md)
- [Security 2FA](./security-2fa.md)
- [Security passkeys](./security-passkeys.md)
- [Security SSH keys](./security-ssh-keys.md)
- [Appearance](./appearance.md)
- [Create repository](./create-repository.md)
- [Repository home](./repo-home.md)
- [File browser](./file-browser.md)
- [Changes](./changes.md)
- [Clone](./clone.md)
- [Stars](./stars.md)
- [Bookmarks](./bookmarks.md)
- [Issues](./issues.md)
- [Pull requests](./pull-requests.md)
- [Actions runs](./actions-runs.md)
- [Repository settings](./repo-settings.md)
- [Repository actions settings](./repo-actions-settings.md)

API and protocol surfaces:

- [Health](./health.md)
- [Git HTTP](./git-http.md)
- [Git SSH](./git-ssh.md)
- [GitHub import](./github-import.md)
- [Teams](./teams.md)
- [Actions Connect RPC](./actions-connect-rpc.md)
- [Dev mailbox](./mailbox.md)
