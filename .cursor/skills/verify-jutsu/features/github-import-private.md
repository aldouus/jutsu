# GitHub import (private)

PAT import of a private GitHub repo: visibility stays private, PAT is not kept at rest.

## Sub-features

- `enqueue` `POST /api/repositories/import` with `github_url`, `visibility`, optional PAT.
- `private-visibility` created repo is private when asked.
- `no-pat-at-rest` Oban job args / repo row do not store the PAT.

## How to get to it (user POV)

- API only (see [GitHub import](./github-import.md)).

## Driving it with api.sh

Preconditions:

- Needs secret: a GitHub PAT that can read a private repo, plus that repo URL. Closest stub without a PAT is a public URL enqueue (not this feature).

- **Import.**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - -X POST http://127.0.0.1:4000/api/repositories/import \
    -H "Authorization: Bearer $(cat /tmp/jutsu-verify/run/access.token)" \
    -H "content-type: application/json" \
    -d '{"github_url":"https://github.com/<org>/<private>","visibility":"private","access_token":"<PAT>"}'
  ```
  202 + `import_status: pending`. Poll `GET /api/repositories/{owner}/{name}` until import finishes or fails.
- **Visibility.** Repo `visibility` is `private`. Anon GET 401/404.
- **PAT at rest.** Inspect the Oban job (dev LiveDashboard or `oban_jobs` row) and the repo record: no PAT field. `imported_from_url` may exist.
- **Proof.** `/tmp/jutsu-verify/evidence/github-import-private/`.

## Gotchas

- Needs secret: GitHub PAT. A public Hello-World 202 is [github-import](./github-import.md), not this journey.
- Import keeps the PAT in job args and defaults to public ([T-79](https://linear.app/dous/issue/T-79/github-import-keeps-the-pat-in-job-args-and-defaults-to-public)). The expose: enqueue with a PAT and `visibility: private`, then read the Oban args (PAT present) and the repo row (`visibility: public` if omitted or ignored). Do not treat 202 as a finished private import.
