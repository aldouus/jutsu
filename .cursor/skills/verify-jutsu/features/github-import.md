# GitHub import

`POST /api/repositories/import` enqueues a GitHub import. There is no web UI.

## Sub-features

- `import-enqueue` accepts `github_url` and returns 202 with `import_status: "pending"`.
- `import-worker` is `GithubImportWorker` on the Oban `imports` queue.

## How to get to it (user POV)

- API only. No explore/settings entry point.

## Driving it with api.sh

Preconditions:

- `api.sh login` as a user who can create repos.
- A GitHub URL. Live GitHub and tokens stay behind the existing worker/HTTP client.

- **Enqueue.**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -X POST http://127.0.0.1:4000/api/repositories/import \
    -H "Authorization: Bearer $(cat /tmp/jutsu-verify/run/access.token)" \
    -H "content-type: application/json" \
    -d '{"github_url":"https://github.com/octocat/Hello-World","visibility":"public"}'
  ```
- **Observe.** HTTP 202 and `import_status` pending. That is the local enqueue. Completing the clone from GitHub is unproven without network credentials.
- **Proof.** Response body under `/tmp/jutsu-verify/evidence/github-import/`.

## Gotchas

- There is no UI. Do not mark a web path verified.
- A 202 is not a finished import. Live GitHub remains a production boundary.
- PAT stays in Oban args and visibility defaults to public ([T-79](https://linear.app/dous/issue/T-79/github-import-keeps-the-pat-in-job-args-and-defaults-to-public)). Private+PAT journey: [github-import-private](./github-import-private.md).
