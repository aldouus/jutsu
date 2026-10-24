# Repository settings

`/{owner}/{repo}/settings` edits name, about, visibility, and can delete the repository.

## Sub-features

- `settings-general` fields `Name` (label `Repository Name`), `About`, visibility `Public` / `Private`, `Save Changes`.
- `settings-nav` tabs `General` and `Actions`.
- `settings-delete` danger zone `Delete` → dialog `Delete repository` requiring typed `owner/repo`.

## How to get to it (user POV)

- Repo tab `Settings`.
- Open `/admin/verify-demo/settings`.

## Driving it with browser.mjs

Preconditions:

- Signed in as a user with repo admin (owner). Repo exists.

- **Open.** `goto /admin/verify-demo/settings`.
- **Edit about.** Fill `About`, `click --role button --name "Save Changes"`. Reload and assert the text.
- **Do not delete** the shared `verify-demo` repo during a multi-feature run. If proving delete, create a disposable repo first, type `admin/disposable` into the confirm field, and `click --role button --name "Delete repository"`. Second view: `/admin/disposable` is gone and explore does not list it.
- **Proof.** `/tmp/jutsu-verify/evidence/repo-settings/`.

## Gotchas

- Delete is irreversible. Use a throwaway repo.
- Visibility changes affect explore. A private repo disappearing from `/` is expected.
