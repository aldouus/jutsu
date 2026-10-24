# Changes

`/{owner}/{repo}/changes` lists Jujutsu/git changes. `/{owner}/{repo}/change/:id` redirects to the bookmark-scoped detail.

## Sub-features

- `changes-list` paginates changes.
- `changes-empty` is the correct state with no commits.
- `change-detail` opens `/{owner}/{repo}/{bookmark}/change/{changeId}`.

## How to get to it (user POV)

- Repo tab `Changes`.
- Open `/admin/verify-demo/changes`.

## Driving it with browser.mjs

Preconditions:

- Repo exists. History requires a push.

- **Open.** `goto /admin/verify-demo/changes` or `click` the `Changes` tab.
- **Empty or list.** With no commits, the list is empty. After a push, a change row links to the detail.
- **Proof.** `/tmp/jutsu-verify/evidence/changes/` plus `GET /api/commits`.

## Gotchas

- `/change/:changeId` without a bookmark redirects. Drive the bookmark-scoped URL after the redirect.
- Do not invent commits through the REST create-commit admin paths when proving the user list.
