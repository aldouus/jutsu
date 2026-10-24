# Preferences and appearance

Save user preferences and confirm they reload.

## Sub-features

- `get` `GET /api/users/:user_id/preferences`.
- `patch` `PATCH /api/users/:user_id/preferences`.
- `appearance-ui` `/settings/appearance` radios persist via that API (see [Appearance](./appearance.md)).

## How to get to it (user POV)

- `/settings/appearance`. Profile may expose other preference keys.

## Driving it with browser.mjs

Preconditions:

- Signed in.

- **UI.** `goto /settings/appearance`. Select `Icons only`. Reload. Radio stays selected; repo tab labels hide.
- **API.**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS \
    "http://127.0.0.1:4000/api/users/${USER_ID}/preferences" \
    -H "Authorization: Bearer $(cat /tmp/jutsu-verify/run/access.token)"
  ```
  PATCH a documented field, GET again, values match.
- **Restore.** `Text & Icons` so later journeys keep labels.
- **Proof.** `/tmp/jutsu-verify/evidence/preferences-and-appearance/`.

## Gotchas

- Preference is server-side, not localStorage. A selected radio that resets on reload is a fail.
- `Icons only` breaks other recipes that click `Issues` / `PRs` by name. Restore after.
