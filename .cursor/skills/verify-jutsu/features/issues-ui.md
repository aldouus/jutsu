# Issues UI

Create, list, detail, and assign from the repo Issues tab.

## Sub-features

- `list` `/{owner}/{repo}/issues` with Open/Closed filters.
- `create` title-only `New issue`.
- `detail` `/{owner}/{repo}/issues/{id}` close / reopen / delete.
- `assign` assignees on the issue.

## How to get to it (user POV)

- Repo tab `Issues` (see [Issues](./issues.md)).

## Driving it with browser.mjs

Preconditions:

- Signed in as owner. Repo exists.

- **List.** `goto /admin/verify-demo/issues`. Heading `Issues`.
- **Create.** `click --role button --name "New issue"`. `fill --placeholder "Issue title" --value "Verify issue"`. `Create issue`.
- **Detail.** Title `Verify issue`. Close / reopen.
- **Assign.** If an assignee control exists, add the owner. Else record that assign is API-only (`POST /api/issue_assignees`, admin-gated).
- **Second view.** Filter `Closed` / `Open`. `GET /api/issues`.
- **Proof.** `/tmp/jutsu-verify/evidence/issues-ui/`.

## Gotchas

- Create is title-only. There is no description field.
- Conversation comments are not mounted (`comments={[]}`) ([T-87](https://linear.app/dous/issue/T-87/actions-settings-comments-and-pr-workflows-are-stubs)). Do not call a created title a complete issue thread.
- Non-member REST create is [repo-authz-writes](./repo-authz-writes.md) / T-68, not this UI.
