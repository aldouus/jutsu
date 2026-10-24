# Issues

Users list, create, close, reopen, edit, and delete issues on a repository.

## Sub-features

- `issues-list` at `/{owner}/{repo}/issues` with filters `{n} Open` / `{n} Closed`.
- `issues-empty` shows `No open issues` / `No closed issues`.
- `issues-create` uses `New issue`, placeholder `Issue title`, `Create issue`, `Cancel`.
- `issues-detail` at `/{owner}/{repo}/issues/{issueId}` with `Close issue`, `Reopen issue`, `Delete`.

## How to get to it (user POV)

- Repo tab `Issues`.
- Open `/admin/verify-demo/issues`.

## Driving it with browser.mjs

Preconditions:

- Signed in as a user who can create issues (repo owner). Repo exists.

- **Open list.** `goto /admin/verify-demo/issues`. Heading `Issues`.
- **Create.** `click --role button --name "New issue"`. `fill --placeholder "Issue title" --value "Verify issue"`. `click --role button --name "Create issue"`.
- **Detail.** The issue page shows `Verify issue`.
- **Close.** `click --role button --name "Close issue"`. Filter `Closed` lists it.
- **Proof.** `/tmp/jutsu-verify/evidence/issues/` plus `GET /api/issues`.

## Gotchas

- `New issue` is hidden without `canCreate`. That is a permission miss, not an empty-state pass.
- Title-only create is the UI. There is no description field on the create panel.
- Non-member `POST /api/issues` returns 403 and still inserts ([T-68](https://linear.app/dous/issue/T-68/repo-writes-return-403-but-still-save)). Drive: [repo-authz-writes](./repo-authz-writes.md).
- Conversation comments are not routed ([T-87](https://linear.app/dous/issue/T-87/actions-settings-comments-and-pr-workflows-are-stubs)). Drive: [comments](./comments.md). UI assign/list: [issues-ui](./issues-ui.md).
