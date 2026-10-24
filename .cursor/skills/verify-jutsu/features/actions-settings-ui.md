# Actions settings UI

Secrets, variables, and runners pages under repo settings.

## Sub-features

- `tab` `/{owner}/{repo}/settings/actions`.
- `secrets` / `variables` / `runners` panels from `components/actions/`.

## How to get to it (user POV)

- Repo settings → `Actions` (see [Repository actions settings](./repo-actions-settings.md)).

## Driving it with browser.mjs

Preconditions:

- Signed in. Repo exists.

- **Open.** `goto /admin/verify-demo/settings/actions`.
- **Observe.** Copy `Coming soon`. Registration token, runner list, secrets, and variables are not mounted.
- **REST is not the page.** `GET /api/actions/secrets|variables|runners` after login may 200. That does not verify this UI.
- **Proof.** `/tmp/jutsu-verify/evidence/actions-settings-ui/`.

## Gotchas

- Stub ([T-87](https://linear.app/dous/issue/T-87/actions-settings-comments-and-pr-workflows-are-stubs)). The drive is the expose: the page is only `Coming soon`. Do not mark the tab complete via REST.
