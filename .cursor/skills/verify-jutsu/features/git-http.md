# Git HTTP

Git smart HTTP lives at the API root (not under `/api`): `/{owner}/{repo}/info/refs` and `git-upload-pack` / `git-receive-pack`.

## Sub-features

- `git-info-refs-fetch` `GET /{owner}/{repo}/info/refs?service=git-upload-pack`.
- `git-clone` `git ls-remote` / `git clone` against `http://127.0.0.1:4000/{owner}/{repo}.git`.
- `git-push` authenticated `git-receive-pack`.
- `git-auth` accepts Bearer or Basic (username/email + password). Public fetch is allowed when `allow_unauthenticated_fetch` is true.

## How to get to it (user POV)

- Clone/push URLs from the [Clone](./clone.md) dropdown, pointed at the API host in local verify (`http://127.0.0.1:4000`).

## Driving it with api.sh

Preconditions:

- Repo `admin/verify-demo` exists (empty is enough for info-refs).
- For a non-empty clone, push at least one commit.

- **Info refs.** `bash .cursor/skills/verify-jutsu/scripts/api.sh git-refs admin verify-demo`. Status is 200 and the body starts with the git-upload-pack banner.
- **ls-remote.** `git ls-remote http://127.0.0.1:4000/admin/verify-demo.git`.
- **Push (authenticated).**
  ```bash
  git -c http.extraHeader="Authorization: Bearer $(cat /tmp/jutsu-verify/run/access.token)" \
    push http://127.0.0.1:4000/admin/verify-demo.git HEAD:refs/heads/main
  ```
  after `api.sh login`.
- **Second view.** Repo [Changes](./changes.md) or `git ls-remote` shows the new ref. On-disk `apps/api/priv/jj/repos/admin/verify-demo.git` updates.
- **Proof.** `/tmp/jutsu-verify/evidence/git-http/` (headers + refs).

## Gotchas

- Web `NEXT_PUBLIC_APP_URL` clone strings are not the verify git endpoint. Talk to `:4000`.
- Empty repos return info-refs without heads. That is not a failed server.
- Do not use the Next rewrite `/api/...` for git paths.
- Dumb HTTP on a private repo is open ([T-70](https://linear.app/dous/issue/T-70/private-repos-are-readable-over-dumb-git-http)). Drive: `GET /{owner}/{private}/HEAD` and `/info/refs` without `service=` as anon — 200 and refs/blobs. Full journey: [git-http-clone-push](./git-http-clone-push.md).
- Refresh tokens work as git bearer ([T-73](https://linear.app/dous/issue/T-73/refresh-tokens-work-as-api-and-git-bearer-tokens)). Basic auth skips TOTP ([T-78](https://linear.app/dous/issue/T-78/git-basic-auth-and-passkey-login-skip-2fa)).
