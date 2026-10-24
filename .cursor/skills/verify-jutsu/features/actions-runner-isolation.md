# Actions runner isolation

A runner registered for repo A cannot take repo B's task or secrets.

## Sub-features

- `token-scope` registration token is bound to `owner_type` + `owner_id`.
- `fetch-task` `FetchTask` only returns jobs for that owner.
- `secrets` decrypted secrets in the task are only that owner's.

## How to get to it (user POV)

- Two repos, two registration tokens, one `act_runner`. Not in the web UI.

## Driving it with api.sh

Preconditions:

- Needs secret: `act_runner` (or a Connect client that speaks `FetchTask`). Two repos A and B. A queued task + secret on B.

- **Register on A.** POST registration-token for repo A. Register the runner.
- **Queue work on B.** Push a workflow on B or insert a run/task for B. Create secret `B_SECRET` on B (`POST /api/actions/secrets`).
- **Fetch as A's runner (expose).** Connect `FetchTask` with A's `x-runner-uuid` / `x-runner-token`. Expect empty task list — not B's job and not `B_SECRET`.
- **Proof.** `/tmp/jutsu-verify/evidence/actions-runner-isolation/`.

## Gotchas

- A runner can take any repo's job and its secrets ([T-72](https://linear.app/dous/issue/T-72/a-runner-can-take-any-repos-job-and-its-secrets)). The FetchTask drive is the expose: A's runner receives B's task payload including decrypted secrets. `connect-ping` is not this check.
- Empty labels mean any runner (`tasks.ex`). Record that if you see it.
- Needs secret: runner binary. Without it, do not mark isolation proven.
