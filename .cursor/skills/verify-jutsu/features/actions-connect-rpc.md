# Actions Connect RPC

Runners talk to `POST /api/actions/*` with protobuf bodies. This is the real runner surface.

## Sub-features

- `rpc-ping` `POST /api/actions/ping.v1.PingService/Ping` (unauthenticated).
- `rpc-register` `RunnerService/Register` with a registration token from `POST /api/actions/runners/registration-token`.
- `rpc-work` `Declare`, `FetchTask`, `UpdateTask`, `UpdateLog` require `x-runner-uuid` and `x-runner-token`.

## How to get to it (user POV)

- An `act_runner` process, not the web app. Web [Actions runs](./actions-runs.md) only displays runs the runner reported.

## Driving it with api.sh

Preconditions:

- API is up.

- **Ping.** `bash .cursor/skills/verify-jutsu/scripts/api.sh connect-ping`. A 200 with `content-type: application/proto` (or a structured Connect error) is the local ping.
- **Token.** After login, `POST /api/actions/runners/registration-token` with `{"owner_type":"repository","owner_id":"<repo-uuid>"}`.
- **Register / fetch** need a real runner binary and are unproven without one.
- **Proof.** Ping headers/body under `/tmp/jutsu-verify/evidence/actions-connect-rpc/`.

## Gotchas

- JSON `{"code","message"}` on a proto POST means the handler rejected the body. Still record it; do not swap in the REST `/api/actions/runs` list and call RPC verified.
- No runner is seeded.
- A runner can take any repo's job and secrets ([T-72](https://linear.app/dous/issue/T-72/a-runner-can-take-any-repos-job-and-its-secrets)). Drive: [actions-runner-isolation](./actions-runner-isolation.md). Checkout/TLS: [T-81](https://linear.app/dous/issue/T-81/workflow-checkout-runs-refs-through-a-shell-and-turns-off-tls).
