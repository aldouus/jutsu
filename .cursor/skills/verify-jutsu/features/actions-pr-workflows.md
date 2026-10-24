# Actions pull_request workflows

A `pull_request` trigger in `.jutsu/workflows` must dispatch a run when a PR is opened or updated.

## Sub-features

- `on-pull-request` workflow YAML `on: pull_request`.
- `dispatch` `Jutsu.Actions.EventDispatcher.dispatch_pull_request/4`.
- `run` appears under `/actions` for that PR event.

## How to get to it (user POV)

- Open or push to a PR on a repo that has a pull_request workflow.

## Driving it with api.sh

Preconditions:

- Repo with a workflow file that matches `pull_request`. Two bookmarks. Ability to create a PR.

- **Create PR.** Web or `POST /api/pull_requests`.
- **Observe.** `GET /api/actions/runs?repository_id=` gets a new run with `event=pull_request`. Repo `/actions` lists it.
- **Proof.** `/tmp/jutsu-verify/evidence/actions-pr-workflows/`.

## Gotchas

- `dispatch_pull_request/4` is never called ([T-87](https://linear.app/dous/issue/T-87/actions-settings-comments-and-pr-workflows-are-stubs)). The drive is the expose: after a real PR create, runs list stays empty (or only `push` events). A push-triggered run is [actions-runner](./actions-runner.md), not this trigger.
- Path filters are regex, not globs ([T-81](https://linear.app/dous/issue/T-81/workflow-checkout-runs-refs-through-a-shell-and-turns-off-tls)).
