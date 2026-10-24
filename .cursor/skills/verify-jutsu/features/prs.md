# Pull requests (create, review, merge)

Create a PR, review it, leave review comments, react, and merge.

## Sub-features

- `create` `POST /api/pull_requests` / web `Create Pull Request`.
- `review` `POST /api/pull_request_reviews`.
- `review-comments` `POST /api/review_comments`.
- `reactions` `POST /api/reactions` / `toggle`.
- `merge` `POST /api/pull_requests/:id/merge` and the files-route `Merge` control.

## How to get to it (user POV)

- Repo tab `PRs` (see [Pull requests](./pull-requests.md)). Merge UI is on the files route, not the conversation page.

## Driving it with browser.mjs

Preconditions:

- Two bookmarks on the repo. Signed in as owner.

- **Create.** `goto /admin/verify-demo/pulls`. `Create Pull Request`. Source/target + title. Submit. Detail URL `.../pulls/{n}`.
- **Review / comments / reactions.** Use the files route `.../pulls/{n}/files/{path}` for inline comment. Conversation comment is [comments](./comments.md).
- **Merge.** Open the files route. Choose `Merge` / `Rebase` / `Squash` if `canMerge`. Target bookmark advances.
- **REST create as outsider.** Same body as [repo-authz-writes](./repo-authz-writes.md). Expect 403 and no row.
- **Proof.** `/tmp/jutsu-verify/evidence/prs/`.

## Gotchas

- Create has the halt bug ([T-68](https://linear.app/dous/issue/T-68/repo-writes-return-403-but-still-save)): outsider POST 403 + row. That is the expose for authz, not a successful owner create.
- Conversation comments and `pull_request` workflow dispatch are stubs ([T-87](https://linear.app/dous/issue/T-87/actions-settings-comments-and-pr-workflows-are-stubs)). A merged PR does not prove comments or Actions on pull_request.
- Empty source/target selects mean you have one bookmark. Push a second; do not call the empty list a create.
