# Repo read authz

Blobs, commit files, tree, and diff on a private repo are owner/collaborator only.

## Sub-features

- `blob-content` `GET /api/blobs/:id/content`.
- `commit-files` `GET /api/commit_files` and `GET /api/commit_files/:id`.
- `tree` `GET /api/files/tree`.
- `diff` `GET /api/commits/:id/diff`.
- `file-content` `GET /api/files/content`.

## How to get to it (user POV)

- File browser and change pages on a private repo. REST is the leak.

## Driving it with api.sh

Preconditions:

- Owner has a private repo with at least one pushed commit (see [git-http-clone-push](./git-http-clone-push.md)). Collect a blob id, commit id, and file path. Second user `outsider` is logged in. Also try anonymous.

- **Blob (expose).**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - \
    "http://127.0.0.1:4000/api/blobs/${BLOB_ID}/content" \
    -H "Authorization: Bearer ${OUTSIDER_TOKEN}"
  ```
  Expect 403/404, not file bytes.
- **Commit files list (expose).** `GET /api/commit_files` as anon or outsider. Must not list the private repo's files.
- **Tree (expose).** `GET /api/files/tree?repository_id=<private>` as outsider. Expect 403. Must not list another bookmark's repo.
- **Diff (owner).** As owner of the private repo, `GET /api/commits/${COMMIT_ID}/diff` must be 200 with a diff, not 404.
- **Proof.** `/tmp/jutsu-verify/evidence/repo-read-authz/`.

## Gotchas

- Blob and commit file reads leak across repos ([T-76](https://linear.app/dous/issue/T-76/blob-and-commit-file-reads-leak-across-repos)): any auth user can read any blob uuid; `commit_files` index is globally listable; tree can follow a bookmark's repo, not the authorized one. Those GETs are the expose.
- Commit diff returns 404 for the owner of a private repo ([T-77](https://linear.app/dous/issue/T-77/commit-diff-returns-404-for-the-owner-of-a-private-repo)). The owner GET is the expose. Do not use a public repo and call private diff proven.
- Public-repo reads are not this feature.
