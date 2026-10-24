# Security 2FA

Profile security can enable TOTP, show recovery codes, and disable 2FA.

## Sub-features

- `2fa-setup` starts from `Set up 2FA` and shows `Scan QR code`.
- `2fa-secret` toggles `Show secret key` / `Hide secret key`.
- `2fa-enable` verifies a 6-digit OTP.
- `2fa-recovery` shows `Recovery codes` with `Copy` and download `jutsu-backup-codes.txt`.
- `2fa-disable` uses `Disable 2FA`.

## How to get to it (user POV)

- `/settings/profile` → `Set up 2FA` or `Disable 2FA`.

## Driving it with browser.mjs

Preconditions:

- Signed in. 2FA is off for the first enable journey.

- **Open profile.** `goto /settings/profile`.
- **Start.** `click --role button --name "Set up 2FA"`. The bottom-bar wizard shows `Scan QR code`.
- **Verify.** Enter a current TOTP code and `Verify`.
- **Codes.** Acknowledge recovery codes before leaving.
- **Proof.** Re-open profile: `Disable 2FA` is present. A later [TOTP login](./totp-login.md) challenges on password.

## Gotchas

- There is no seeded TOTP secret. Without an authenticator (or manual OTP from the shown secret), enable fails. Record that; do not stub `/auth/2fa/enable`.
- Disable needs a current OTP. Losing the secret locks the account for this journey.
- Setup sets `totp_enabled: false` and puts the secret on a QuickChart URL ([T-74](https://linear.app/dous/issue/T-74/2fa-setup-turns-off-totp-and-sends-the-secret-to-quickchart)). Drive: [auth-2fa](./auth-2fa.md) `POST /api/auth/2fa/setup` then `GET /api/auth/me`.
- Git basic auth and passkey login skip the challenge ([T-78](https://linear.app/dous/issue/T-78/git-basic-auth-and-passkey-login-skip-2fa)).
