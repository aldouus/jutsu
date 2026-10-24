# Repo update and delete

Rename, visibility change, and delete remove only the intended directory.

## Sub-features

- `rename` `PATCH /api/repositories/:id` name/url.
- `visibility` public ↔ private.
- `delete` `DELETE /api/repositories/:id` drops the row and `priv/jj/repos/{owner}/{name}.git` only.

## How to get to it (user POV)

- `/{owner}/{repo}/settings` ([Repository settings](./repo-settings.md)).

## Driving it with api.sh

Preconditions:

- Login as owner. Create `verify-upd` (public).

- **Visibility.** PATCH `{"visibility":"private"}`. `GET /api/repositories/{owner}/verify-upd` as anon is 404/401. Owner GET still 200.
- **Rename.** PATCH `{"name":"verify-upd-2"}` (or the fields the schema accepts). Old path 404s. New path 200. Old dir gone; new dir present.
- **Delete.** DELETE the id. GET 404. `test ! -d apps/api/priv/jj/repos/{owner}/verify-upd-2.git`. Sibling repos remain.
- **Web.** Settings → visibility / delete confirmation, then the same second reads.
- **Proof.** `/tmp/jutsu-verify/evidence/repo-update-delete/`.

## Gotchas

- Delete is `File.rm_rf!` on the stored url ([T-69](https://linear.app/dous/issue/T-69/repo-url-can-escape-the-storage-root)). If create accepted a traversed url, delete removes that path. Confirm the removed dir is under `priv/jj/repos`.
- Anon list still omits private repos only if show-by-url honors visibility.
