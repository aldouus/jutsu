# Git SSH clone and push

Upload an SSH key, then clone and push over port 2222.

## Sub-features

- `key-upload` `POST /api/auth/ssh-keys` (see [Security SSH keys](./security-ssh-keys.md)).
- `listen` daemon on `:2222`.
- `ls-remote` / `clone` / `push` over `ssh://127.0.0.1:2222/{owner}/{repo}`.

## How to get to it (user POV)

- Clone dropdown SSH URL. Key in profile security.

## Driving it with api.sh

Preconditions:

- `ssh-keygen -t ed25519 -N "" -f /tmp/jutsu-verify/run/id_ed25519`. POST the `.pub` to `/api/auth/ssh-keys`. Repo exists.

- **Listen.** `ss -lntp | grep 2222` owned by this run's API.
- **Fetch / push.**
  ```bash
  GIT_SSH_COMMAND="ssh -p 2222 -i /tmp/jutsu-verify/run/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" \
    git ls-remote ssh://127.0.0.1:2222/admin/verify-demo
  ```
  Then push a commit the same way. Second `ls-remote` shows the new sha.
- **Proof.** `/tmp/jutsu-verify/evidence/git-ssh-clone-push/`.

## Gotchas

- Needs a key pair you generate in the run dir. There is no seeded key. A listening `:2222` is not a successful clone.
- SSH requires a repo role; anon public read is denied. That is expected.
- Dev binds 2222 even when `SSH_ENABLED=false` (prod-only flag). Note it; do not turn the daemon off in this PR.
