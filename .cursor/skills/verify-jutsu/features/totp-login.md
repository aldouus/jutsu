# TOTP login

When 2FA is enabled, password login returns a challenge and the form asks for an authenticator or backup code.

## Sub-features

- `totp-challenge` replaces the password form with `Authentication code`.
- `totp-verify` submits `Verify` with a 6-digit code.
- `totp-backup` switches via `Use a backup code instead`.
- `totp-back` returns via `Back to sign in`.

## How to get to it (user POV)

- Sign in with a 2FA-enabled account on `/login` or the bottom-bar panel.

## Driving it with browser.mjs

Preconditions:

- Doctor is green.
- The user has 2FA enabled (see [Security 2FA](./security-2fa.md)). Seeds do not enable 2FA.

- **Password step.** Sign in with email and password. The form heading/copy becomes `Enter the code from your authenticator app.`
- **Code.** Fill `Authentication code` (6 digits) and `click --role button --name Verify`.
- **Backup path.** Choose `Use a backup code instead`, fill `Backup code` (`ABCD1234` placeholder), `Verify`.
- **Session.** Redirect to `/` and avatar visible.
- **Proof.** `/tmp/jutsu-verify/evidence/totp-login/`.

## Gotchas

- Seeds do not enable 2FA. You must set it up first, and TOTP codes are time-based. There is no seeded authenticator.
- A password-only login of the seed admin is not this feature.
- `Use a passkey` on this step is [Passkey login](./passkey-login.md), not TOTP.
- Setup/challenge details and T-74 / T-78: [auth-2fa](./auth-2fa.md).
