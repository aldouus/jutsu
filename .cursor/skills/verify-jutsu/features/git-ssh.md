# Git SSH

The API SSH daemon on port `2222` serves `git-upload-pack` / `git-receive-pack` with public-key auth.

## Sub-features

- `ssh-listen` binds `:2222` when the API process starts (`Jutsu.SSH.Daemon`).
- `ssh-auth` accepts keys registered in [Security SSH keys](./security-ssh-keys.md).
- `ssh-fetch-push` runs git over `ssh://127.0.0.1:2222/admin/verify-demo`.

## How to get to it (user POV)

- Clone dropdown `SSH` URL, with the host/port used by this instance (`127.0.0.1:2222`).

## Driving it with api.sh

Preconditions:

- An SSH public key is added for the user.
- Matching private key is in the agent or a temp identity file.
- Repo exists.

- **Listen.** `ss -lntp | grep 2222` is owned by the API process this run started.
- **Clone.**
  ```bash
  GIT_SSH_COMMAND="ssh -p 2222 -i /tmp/jutsu-verify/run/id_ed25519 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null" \
    git ls-remote ssh://127.0.0.1:2222/admin/verify-demo
  ```
- **Proof.** Command output plus the registered key list.

## Gotchas

- Host keys are generated on first API boot under `apps/api/priv/ssh/host_keys`.
- Password SSH is not accepted.
- Compose maps host 22→2222; this skill uses 2222 directly.
- End-to-end key upload + clone/push: [git-ssh-clone-push](./git-ssh-clone-push.md). A listening `:2222` is not a clone.
