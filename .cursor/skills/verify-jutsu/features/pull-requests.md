# Pull requests

Users list, create, comment, and merge pull requests.

## Sub-features

- `pr-list` at `/{owner}/{repo}/pulls`. Empty copy is `No pull requests yet`.
- `pr-create` uses `Create Pull Request` / `New` with placeholders `Source`, `Target`, `Pull request title`, `Description (optional)`.
- `pr-detail` at `/{owner}/{repo}/pulls/{number}` with `Comment`.
- `pr-files` at `.../pulls/{number}/files/{path}` with inline `Comment`.
- `pr-merge` offers `Merge` and strategy items `Rebase`, `Merge`, `Squash`.

## How to get to it (user POV)

- Repo tab `PRs`.
- Open `/admin/verify-demo/pulls`.

## Driving it with browser.mjs

Preconditions:

- Signed in. Repo exists. Source and target bookmarks exist (two pushes or two bookmarks). A single-bookmark empty repo cannot create a PR.

- **Open list.** `goto /admin/verify-demo/pulls`.
- **Create.** `click --role button --name "Create Pull Request"` (or `New`). Choose source and target. Fill `Pull request title`. `click --role button --name Create`.
- **Detail.** Comment via `Comment`. Merge via `Merge` only if `canMerge`.
- **Proof.** `/tmp/jutsu-verify/evidence/pull-requests/` plus `GET /api/pull_requests`.

## Gotchas

- Without two bookmarks the source/target selects are empty. Keep the journey; push a second bookmark first. Do not call the empty list a successful create.
- There is no separate approve/reject review UI — conversation + inline comments + merge.
- Create has the halt bug ([T-68](https://linear.app/dous/issue/T-68/repo-writes-return-403-but-still-save)). Conversation comments and `pull_request` workflow dispatch are stubs ([T-87](https://linear.app/dous/issue/T-87/actions-settings-comments-and-pr-workflows-are-stubs)). Drives: [prs](./prs.md), [comments](./comments.md), [actions-pr-workflows](./actions-pr-workflows.md).
