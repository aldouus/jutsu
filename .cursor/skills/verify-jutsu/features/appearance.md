# Appearance

`/settings/appearance` sets how the bottom bar renders: text, icons, or both.

## Sub-features

- `appearance-page` shows heading `Appearance` and `Bottom Bar Display`.
- `appearance-mode` has radios `name="display-mode"`: `Text only`, `Text & Icons`, `Icons only`.

## How to get to it (user POV)

- From profile settings, choose `Customize appearance`.
- Open `/settings/appearance`.

## Driving it with browser.mjs

Preconditions:

- Signed in.

- **Open.** `goto /settings/appearance`. Heading `Appearance`.
- **Change.** `click --role radio --name "Icons only"`. Reload the page. The radio remains selected and repo tab labels hide.
- **Restore.** `click --role radio --name "Text & Icons"` so later journeys keep visible labels.
- **Proof.** `/tmp/jutsu-verify/evidence/appearance/`.

## Gotchas

- `Icons only` hides the `Code` / `PRs` / `Issues` text used by other recipes. Restore `Text & Icons` after the journey.
- Preference is stored via `/users/{id}/preferences`, not localStorage. Full save+reload: [preferences-and-appearance](./preferences-and-appearance.md).
