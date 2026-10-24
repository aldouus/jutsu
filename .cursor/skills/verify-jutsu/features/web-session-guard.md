# Web session guard

The Next proxy and `getSession` must accept a real API token and reject a forged one.

## Sub-features

- `protected-routes` `/settings` and `/new` redirect logged-out users to login.
- `real-token` a cookie set from `POST /api/auth/login` lets those routes render.
- `forged-token` a JWT signed with the wrong secret (or `decodeJwt` without verify) must be rejected.

## How to get to it (user POV)

- Open `/settings/profile` logged out, then after sign-in. Create-repo `/new` is listed as protected but has no page ([T-87](https://linear.app/dous/issue/T-87/actions-settings-comments-and-pr-workflows-are-stubs)).

## Driving it with browser.mjs

Preconditions:

- Doctor green.

- **Logged out.** `goto /settings/profile`. Must redirect to `/login` (or show the sign-in panel), not profile fields.
- **Real token.** Sign in via the form. `goto /settings/profile`. Heading `Profile Settings`.
- **Forged token.** In the Playwright context, set `jutsu-access-token` to a JWT signed with `wrong-secret` (or the public default if the API is using a different one). `goto /settings/profile`. Must not render profile.
- **Unsigned decode.** The proxy uses `decodeJwt` with no signature check (`apps/web/proxy.ts`). A token with a valid-looking `exp` and garbage signature must still fail `getSession` (`lib/auth/jwt.ts`).
- **Proof.** `/tmp/jutsu-verify/evidence/web-session-guard/`.

## Gotchas

- Tokens are signed with the public default `dev_secret_change_me` ([T-71](https://linear.app/dous/issue/T-71/jwt-tokens-are-signed-with-the-public-default-secret)). A forged token signed with that string will verify. That is the expose: mint a JWT with `dev_secret_change_me` that the API never issued and load `/settings/profile`. Do not treat a successful seed-admin cookie as proof the guard checks signatures.
- `PROTECTED_ROUTE_PREFIXES` is only `/settings` and `/new`. Repo pages are not guarded here.
- `/settings` index and `/new` have no page (T-87). A 404 after a valid session is a missing route, not a guard pass.
