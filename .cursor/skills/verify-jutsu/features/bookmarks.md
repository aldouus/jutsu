# Bookmarks

The bookmark selector on repo pages switches the named bookmark (branch/bookmark) used for files and changes.

## Sub-features

- `bookmark-current` shows the active name (often `main` after a push).
- `bookmark-switch` opens the popover and navigates to `/{owner}/{repo}/{bookmark}`.
- `bookmark-empty` shows `No bookmarks` on a repo that has never been pushed.

## How to get to it (user POV)

- Repo header bookmark button.
- PR create source/target selects (see pull requests).

## Driving it with browser.mjs

Preconditions:

- Repo exists. Switching requires at least one bookmark from a push.

- **Open repo.** `goto /admin/verify-demo`.
- **Empty.** On a fresh repo the selector can show `No bookmarks`.
- **After push.** Open the selector and choose a bookmark. URL becomes `/{owner}/{repo}/{slug}`.
- **Proof.** Snapshot of the selector plus `GET /api/bookmarks`.

## Gotchas

- Seeds and `create-repository` do not create bookmarks. Push first.
- Do not create bookmarks only through the REST POST and call the selector verified.
- Non-member `POST /api/bookmarks` returns 403 and still inserts ([T-68](https://linear.app/dous/issue/T-68/repo-writes-return-403-but-still-save)). Drive: [repo-authz-writes](./repo-authz-writes.md).
