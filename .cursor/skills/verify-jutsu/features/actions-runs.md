# Actions runs

`/{owner}/{repo}/actions` lists workflow runs. `/{owner}/{repo}/actions/{runId}` shows jobs, logs, `Cancel`, and `Re-run`.

## Sub-features

- `actions-list` heading `Workflow runs`.
- `actions-empty` shows `No workflow runs` and mentions `.jutsu/workflows/`.
- `actions-detail` auto-refreshes while a run is active.

## How to get to it (user POV)

- Repo tab `Actions`.
- Open `/admin/verify-demo/actions`.

## Driving it with browser.mjs

Preconditions:

- Repo exists. A run exists only after a workflow file is pushed and a runner executes it. Seeds create neither.

- **Open list.** `goto /admin/verify-demo/actions`.
- **Empty.** `No workflow runs` is the correct first-run state.
- **After a run.** Open `/{owner}/{repo}/actions/{runId}`. `Cancel` / `Re-run` appear for authorized users. Logs render for tasks.
- **Proof.** `/tmp/jutsu-verify/evidence/actions-runs/`. A live run also needs [Actions Connect RPC](./actions-connect-rpc.md) and a registered runner.

## Gotchas

- Repo settings → Actions is a stub (`Coming soon`) and is a different feature.
- Do not treat the empty list as proof that cancel/rerun work.
