# Comments

Issue and pull-request conversation comments on the API and the web.

## Sub-features

- `issue-comments` list/create on an issue.
- `pr-comments` conversation comments on `/{owner}/{repo}/pulls/{n}`.
- `review-comments` inline comments on the files route (separate from conversation).

## How to get to it (user POV)

- Issue detail and PR detail `Comment` box. Review comments on `.../pulls/{n}/files/{path}`.

## Driving it with browser.mjs

Preconditions:

- An issue and a PR exist. Signed in as someone who can comment.

- **Issue.** `goto /admin/verify-demo/issues/{id}`. Type a comment and submit. Reload: the comment is still there.
- **PR conversation.** `goto /admin/verify-demo/pulls/{n}`. Same. The page currently passes `comments={[]}`.
- **API.** There is no router scope for `Jutsu.Repos.Comments`. POST a comment body to any guessed `/api/comments` or `/api/issues/:id/comments` and record the status.
- **Review comments.** `POST /api/review_comments` on a PR file is a different resource; it does not prove conversation comments.
- **Proof.** `/tmp/jutsu-verify/evidence/comments/`.

## Gotchas

- Comments are stubs ([T-87](https://linear.app/dous/issue/T-87/actions-settings-comments-and-pr-workflows-are-stubs)): `comments.ex` has no router scope; PR page hard-codes `comments={[]}`. The drive is the expose: submit is missing or a reload shows no thread, and `/api/comments` 404s. Review comments and a screenshot of the empty PR page are not a working conversation.
