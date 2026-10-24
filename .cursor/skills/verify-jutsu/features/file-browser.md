# File browser

Users browse files at `/files`, `/tree`, and `/blob` for a repository bookmark.

## Sub-features

- `files-index` opens `/{owner}/{repo}/files` and `/{owner}/{repo}/files/{path}`.
- `tree-dir` lists a directory at `/tree/{path}`.
- `blob-file` shows a file at `/blob/{path}` with a breadcrumb `aria-label="breadcrumb"`.

## How to get to it (user POV)

- From repo home, open a folder or file.
- Navigate `/admin/verify-demo/files`.

## Driving it with browser.mjs

Preconditions:

- Repo exists.
- At least one commit with a file (git push). A newly seeded/created repo has none.

- **Open files.** `goto /admin/verify-demo/files`.
- **Open a file** after a push (e.g. `README.md`). The blob viewer shows the contents.
- **Breadcrumb.** The breadcrumb navigation is present.
- **Proof.** Screenshot of the file contents plus `GET /api/files/content` (or git show) as the second view.

## Gotchas

- Empty repos have no tree. That empty state is correct; do not weaken the journey to skip the commit precondition. Push via [Git HTTP](./git-http.md) first, then drive this feature.
- `/tree` and `/blob` are alternate URLs for the same user-visible files.
