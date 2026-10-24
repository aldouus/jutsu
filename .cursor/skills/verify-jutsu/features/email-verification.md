# Email verification

Registration and extra-email flows send a token link that `/verify-email` and `/settings/emails/verify` consume.

## Sub-features

- `verify-registration` opens `/verify-email?token=` and shows `Email verified` or `Verification failed`.
- `verify-extra-email` opens `/settings/emails/verify?token=` from profile email management.
- `resend` from profile uses the icon titled `Resend verification`.

## How to get to it (user POV)

- Follow the link in the verification mail.
- From `/settings/profile`, add an email and choose `Resend verification`.

## Driving it with browser.mjs

Preconditions:

- Doctor is green.
- A verification mail exists in `/dev/mailbox` (register or add-email first).

- **Read mailbox.** `api.sh mailbox` and extract the `token` query.
- **Registration verify.** `goto /verify-email?token=<token>`. Wait for `Email verified` and the `Sign in` link, or `Verification failed`.
- **Extra email.** After adding an email on profile settings, use `/settings/emails/verify?token=`. Success shows `Email verified` then returns to profile.
- **Proof.** Screenshot of the verified state plus the mailbox body.

## Gotchas

- SMTP is unproven live. Tokens come from the local adapter only.
- A used or missing token is `Verification failed`. Keep that as a failure, do not skip to `/auth/me`.
- Primary + secondary API path: [auth-email-verify](./auth-email-verify.md).
