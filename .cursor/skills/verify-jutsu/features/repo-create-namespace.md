# Repo create namespace

Create-repo `url` is derived server-side. Traversal is rejected. Owner is the caller.

## Sub-features

- `derived-url` POST body `url` is ignored; stored url is `{caller}/{name}`.
- `no-traversal` `url` / `name` cannot write outside `priv/jj/repos`.
- `no-owner-spoof` cannot create a repo owned by another user.

## How to get to it (user POV)

- Web [Create repository](./create-repository.md) or `POST /api/repositories`.

## Driving it with api.sh

Preconditions:

- Two users: `alice` (or seed `admin`) and a second caller `charlie`. Login as charlie.

- **Traversal (expose).**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - -X POST http://127.0.0.1:4000/api/repositories \
    -H "Authorization: Bearer $(cat /tmp/jutsu-verify/run/access.token)" \
    -H "content-type: application/json" \
    -d '{"name":"escape","visibility":"public","url":"../../tmp/jutsu-escape"}'
  ```
  Expect 422. `find apps/api/priv/jj/repos /tmp -name '*.git'` must not show a new repo outside `priv/jj/repos`.
- **Owner spoof (expose).** As charlie:
  ```bash
  -d '{"name":"spoofed","visibility":"public","url":"admin/spoofed"}'
  ```
  Expect 201 only if `url` is `charlie/spoofed` and `owner_user_id` is charlie. `GET /api/repositories/admin/spoofed` must 404.
- **Happy path.** `api.sh create-repo verify-ns public` as admin → `admin/verify-ns`.
- **Proof.** `/tmp/jutsu-verify/evidence/repo-create-namespace/` plus `ls` of the git root.

## Gotchas

- Repo url can escape the storage root and owner can be spoofed ([T-69](https://linear.app/dous/issue/T-69/repo-url-can-escape-the-storage-root)). The two drives above are the expose: `../../tmp/...` creates a bare repo outside the root, and charlie's POST with `url: "alice/spoofed"` yields a repo owned by alice. `create-repo` with a matching owner/name is not this feature.
- `File.rm_rf!` on delete makes a successful traversal durable. Clean `/tmp/jutsu-escape.git` if it appears.
