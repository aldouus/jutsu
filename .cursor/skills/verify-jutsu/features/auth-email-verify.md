# Auth email verify

Primary and secondary email verification through the local mailbox.

## Sub-features

- `register-mail` `POST /api/auth/register` queues a verification mail.
- `primary-verify` `GET /api/auth/email/verify/:token` or `/verify-email?token=`.
- `secondary-add` `POST /api/auth/emails` then resend.
- `secondary-verify` `GET /api/auth/emails/verify/:token`.

## How to get to it (user POV)

- Link in the verification mail. Profile `Resend verification` (see [Email verification](./email-verification.md)).

## Driving it with api.sh

Preconditions:

- A unique email. zxcvbn-passing password.

- **Register.**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh register \
    '{"first_name":"V","last_name":"User","username":"vmail","email":"vmail@example.com","password":"JutsuMail-verify-4wRt"}'
  ```
- **Mailbox.** `api.sh mailbox`. Extract the primary token.
- **Verify primary.** `GET /api/auth/email/verify/<token>`. Then login and `GET /api/auth/me`.
- **Secondary.** POST `/api/auth/emails` `{"email":"vmail2@example.com"}`. Mailbox again. `GET /api/auth/emails/verify/<token>`. `GET /api/auth/emails` shows verified.
- **Proof.** `/tmp/jutsu-verify/evidence/auth-email-verify/`.

## Gotchas

- Needs secret for live SMTP. Closest stub is `/dev/mailbox`. A 201 from register is not a verified inbox.
- Tokens are stored plaintext with no TTL. That is not a pass.
