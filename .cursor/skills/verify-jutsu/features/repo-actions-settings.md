# Repository actions settings

`/{owner}/{repo}/settings/actions` is the Actions settings tab. The shipped UI is a placeholder.

## Sub-features

- `actions-settings-tab` is reachable from settings nav `Actions`.
- `actions-settings-stub` shows `Coming soon`.
- Runner, secret, and variable panels exist in `components/actions/` but are not mounted.

## How to get to it (user POV)

- Repo settings → `Actions`.
- Open `/admin/verify-demo/settings/actions`.

## Driving it with browser.mjs

Preconditions:

- Signed in. Repo exists.

- **Open.** `goto /admin/verify-demo/settings/actions`.
- **Observe.** Copy `Coming soon` is visible. Registration token, runner list, secrets, and variables are not on the page.
- **Proof.** Screenshot of the stub. Record that runner/secret/variable management is not user-reachable in the web app.

## Gotchas

- REST `/api/actions/runners|secrets|variables` exists. Driving those endpoints does not verify this page.
- Do not weaken the journey to "REST only" and mark the settings tab complete.
- Stub ([T-87](https://linear.app/dous/issue/T-87/actions-settings-comments-and-pr-workflows-are-stubs)). Same journey: [actions-settings-ui](./actions-settings-ui.md).
