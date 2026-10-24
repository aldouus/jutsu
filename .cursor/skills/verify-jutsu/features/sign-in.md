# Sign in

Sign in authenticates with email and password, sets session cookies, and sends the user to `/`.

## Sub-features

- `signin-page` opens `/login` with heading `Welcome back`.
- `signin-fields` accepts `Email` and `Password`.
- `signin-submit` signs in the seed admin.
- `signin-panel` opens from the bottom-bar `Sign in` button on a logged-out page.
- `signin-session` shows the user avatar instead of `Sign in` / `Sign up`.

## How to get to it (user POV)

- Open `/login`.
- Choose `Sign in` in the bottom bar (panel; mobile label `In`).
- Follow `Sign in` from `/register`.

## Driving it with browser.mjs

Preconditions:

- Doctor is green.
- No session in the Playwright profile (cleanup + relaunch, or use `/login` while logged out).

- **Open page.** `goto /login`. Heading `Welcome back` is visible. Button `Sign in` is present.
- **Enter credentials.** `fill --label Email --value admin@example.com` and `fill --label Password --value JutsuAdmin-verify-9xKq`.
- **Submit.** `click --role button --name "Sign in"`. `wait --url "**/"` (or heading `Public Repositories`).
- **Session.** The bottom bar no longer shows `Sign in`. Opening `/login` again redirects home.
- **Proof.** Snapshot and screenshot `/tmp/jutsu-verify/evidence/sign-in/`. Confirm `api.sh me` after `api.sh login` returns the admin user as a second view.

## Gotchas

- A session already in the persistent browser profile makes `/login` redirect immediately. Cleanup + relaunch, or drive sign-up/login first on a fresh profile.
- `JWT_SECRET` on the Next.js process must match the API. Launch copies it from `apps/api/.env`.
- Failed credentials toast an error and stay on the form. That is not a session.
- Bottom-bar `Sign in` opens a panel with the same fields, not `/login`. Prove both entry points separately.
