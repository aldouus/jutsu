# Sign up

Sign up creates an account from `/register` and starts a session.

## Sub-features

- `signup-page` opens `/register` with heading `Create an account`.
- `signup-fields` collect `Username`, optional `Name`, `Email`, and `Password`.
- `signup-submit` creates the account via `Create account`.
- `signup-panel` opens from bottom-bar `Sign up` (mobile `Up`).

## How to get to it (user POV)

- Open `/register`.
- Choose `Sign up` in the bottom bar.
- Follow `Sign up` from `/login`.

## Driving it with browser.mjs

Preconditions:

- Doctor is green.
- Username `verifyuser` and email `verifyuser@example.com` do not exist.

- **Open page.** `goto /register`. Heading `Create an account`.
- **Fill.** `fill --label Username --value verifyuser`, `fill --label Name --value Verify User`, `fill --label Email --value verifyuser@example.com`, `fill --label Password --value VerifyUser-9xKq`.
- **Submit.** `click --role button --name "Create account"`. The app redirects to `/` and the avatar menu appears.
- **Second view.** `api.sh` login with the same email/password returns `access_token`.
- **Proof.** `/tmp/jutsu-verify/evidence/sign-up/`.

## Gotchas

- Passwords need zxcvbn score ≥ 2. `password123` is accepted by the seed path for admin but can fail registration. Use a unique passphrase.
- Username must match `[a-zA-Z0-9_-]+` and be at least 3 characters.
- Email verification mail is written to the local mailbox; the account still signs in before verify on the happy path. See [Email verification](./email-verification.md).
