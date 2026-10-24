# Actions runner

Register an `act_runner`, run a push workflow, stream logs, cancel, and rerun.

## Sub-features

- `registration-token` `POST /api/actions/runners/registration-token`.
- `register` Connect `RunnerService/Register`.
- `push-dispatch` a push creates a run (`RepoSyncWorker` / `WorkflowDispatchWorker`).
- `logs` `GET /api/actions/tasks/:id/logs`.
- `cancel` / `rerun` REST + web buttons on `/actions/{runId}`.

## How to get to it (user POV)

- Repo `Actions` tab. Runner is a separate `act_runner` process (see [Actions Connect RPC](./actions-connect-rpc.md)).

## Driving it with api.sh

Preconditions:

- Needs secret: a real `act_runner` binary and a workflow file in the repo. Closest stub: `api.sh connect-ping` and `GET /api/actions/runs` → `{"data":[],"next_cursor":null}`. That is not a run.

- **Token.** After login, POST registration-token `{"owner_type":"repository","owner_id":"<repo-uuid>"}`.
- **Register / fetch / update** with the runner using that token.
- **Push.** Push a commit that matches `.jutsu/workflows/*.yml` `on: push`. `GET /api/actions/runs` becomes non-empty. Open `/admin/verify-demo/actions/{runId}`.
- **Logs / cancel / rerun** on that run.
- **Proof.** `/tmp/jutsu-verify/evidence/actions-runner/`.

## Gotchas

- Needs secret: `act_runner`. Ping + empty runs list is not this feature.
- Workflow checkout runs refs through a shell and sets `http.sslVerify false` ([T-81](https://linear.app/dous/issue/T-81/workflow-checkout-runs-refs-through-a-shell-and-turns-off-tls)). Path filters compile globs as regex (also T-81). A green run does not make those safe.
- Runner isolation is [actions-runner-isolation](./actions-runner-isolation.md) / T-72.
- Settings UI is a stub ([T-87](https://linear.app/dous/issue/T-87/actions-settings-comments-and-pr-workflows-are-stubs)).
