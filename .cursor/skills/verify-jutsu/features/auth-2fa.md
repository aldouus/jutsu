# Auth 2FA

Setup, enable, disable, and login challenge with a real TOTP.

## Sub-features

- `setup` `POST /api/auth/2fa/setup` returns secret, backup codes, provisioning URI.
- `enable` `POST /api/auth/2fa/enable` with a current 6-digit code sets `totp_enabled: true`.
- `login-challenge` password login then returns `requires_2fa` + `challenge_token`.
- `verify` `POST /api/auth/2fa/verify` issues tokens.
- `disable` `POST /api/auth/2fa/disable` with a current OTP.

## How to get to it (user POV)

- `/settings/profile` → `Set up 2FA` (see [Security 2FA](./security-2fa.md)). Login challenge is [TOTP login](./totp-login.md).

## Driving it with api.sh

Preconditions:

- `api.sh login` as a user with 2FA off. Needs a real authenticator or `oathtool --totp -b <secret>`.

- **Setup.**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - -X POST http://127.0.0.1:4000/api/auth/2fa/setup \
    -H "Authorization: Bearer $(cat /tmp/jutsu-verify/run/access.token)"
  ```
  Save `secret` and `qr_code_url`. Then `GET /api/auth/me` and record `totp_enabled`.
- **Enable.** POST `/api/auth/2fa/enable` with `{"code":"<6-digit>"}`. `me` must show `totp_enabled: true`.
- **Challenge.** `api.sh login` again: body has `requires_2fa` and no access token. POST `/api/auth/2fa/verify` with `challenge_token` + code.
- **Disable.** POST `/api/auth/2fa/disable` with a current code. `me` is `totp_enabled: false`.
- **Proof.** `/tmp/jutsu-verify/evidence/auth-2fa/`.

## Gotchas

- Needs secret: a real TOTP (authenticator or `oathtool`). Headless Chromium has none. Closest stub is reading `secret` from setup and generating a code locally — that is still a real OTP, not a mocked `/enable`.
- Setup turns `totp_enabled` off and puts the secret on a QuickChart URL ([T-74](https://linear.app/dous/issue/T-74/2fa-setup-turns-off-totp-and-sends-the-secret-to-quickchart)). The setup drive is the expose: `me.totp_enabled` is `false` after setup, and `qr_code_url` starts with `https://quickchart.io/qr`.
- Git basic auth and passkey login skip the challenge ([T-78](https://linear.app/dous/issue/T-78/git-basic-auth-and-passkey-login-skip-2fa)). After enable, `git ls-remote` with `user:password` and passkey authenticate must still require TOTP. They do not today.
- Challenge consume is not atomic (T-78). Replay the same `challenge_token` twice; both must not succeed.
- A password-only seed-admin login is not this feature.
