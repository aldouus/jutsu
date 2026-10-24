# Git HTTP clone and push

Smart clone/push for public and private repos. Dumb HTTP paths are denied on private repos.

## Sub-features

- `smart-fetch-public` `GET /{owner}/{repo}/info/refs?service=git-upload-pack` 200.
- `smart-fetch-private-anon` 401.
- `smart-push-owner` authenticated `git-receive-pack`.
- `dumb-private` `GET /{owner}/{repo}/HEAD`, `/info/refs` (no service), `/objects/...` on a private repo are 401/403.

## How to get to it (user POV)

- Clone dropdown HTTP URL pointed at `:4000` (see [Git HTTP](./git-http.md), [Clone](./clone.md)).

## Driving it with api.sh

Preconditions:

- Public `admin/verify-demo` and a private repo with at least one commit (`secret.txt` on `main`). `api.sh login` as owner.

- **Smart public.** `api.sh git-refs admin verify-demo`. Body starts with the upload-pack banner.
- **Smart private anon.** `curl -sS -D - http://127.0.0.1:4000/admin/secret/info/refs?service=git-upload-pack`. Expect 401.
- **Smart push.**
  ```bash
  git -c http.extraHeader="Authorization: Bearer $(cat /tmp/jutsu-verify/run/access.token)" \
    push http://127.0.0.1:4000/admin/verify-demo.git HEAD:refs/heads/main
  ```
  `git ls-remote` shows the ref.
- **Dumb private (expose).**
  ```bash
  curl -sS -D - http://127.0.0.1:4000/admin/secret/HEAD
  curl -sS -D - http://127.0.0.1:4000/admin/secret/info/refs
  curl -sS -D - "http://127.0.0.1:4000/admin/secret/objects/$(git -C apps/api/priv/jj/repos/admin/secret.git rev-parse HEAD | sed 's/^\(..\)/\1\//')"
  ```
  Expect 401/403 and no ref advertisement / blob bytes.
- **Proof.** `/tmp/jutsu-verify/evidence/git-http-clone-push/`.

## Gotchas

- Private repos are readable over dumb git HTTP ([T-70](https://linear.app/dous/issue/T-70/private-repos-are-readable-over-dumb-git-http)). `determine_operation` maps unknown paths to `:other`, which is allowed. The dumb `HEAD` / `info/refs` / `objects/` GETs without `service=git-upload-pack` are the expose: 200 and the private ref or blob. Smart-fetch 401 on the same repo is not this check.
- `git http-backend` is spawned via a shell (`cat ... | git http-backend`) — also T-70. Do not treat a successful smart push as a dumb-http pass.
- Git bearer accepts refresh tokens and skips TOTP ([T-73](https://linear.app/dous/issue/T-73/refresh-tokens-work-as-api-and-git-bearer-tokens), [T-78](https://linear.app/dous/issue/T-78/git-basic-auth-and-passkey-login-skip-2fa)).
