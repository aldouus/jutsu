# Repo authz writes

A non-member 403 write persists zero rows: commits, issues, PRs, bookmarks, collaborators.

## Sub-features

- `commits` `POST /api/commits`.
- `issues` `POST /api/issues`.
- `prs` `POST /api/pull_requests`.
- `bookmarks` `POST /api/bookmarks`.
- `collaborators` `POST /api/repository_collaborators`.

## How to get to it (user POV)

- API. Web create controls are hidden without `canCreate`; the bug is the REST path.

## Driving it with api.sh

Preconditions:

- Owner creates a repo (`admin/verify-authz`). Register a second user `outsider` and login as outsider. Capture `repository_id` from the owner create.

- **Issue write (expose).**
  ```bash
  BEFORE=$(bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS \
    "http://127.0.0.1:4000/api/issues?repository_id=${REPO_ID}")
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - -X POST http://127.0.0.1:4000/api/issues \
    -H "Authorization: Bearer $(cat /tmp/jutsu-verify/run/access.token)" \
    -H "content-type: application/json" \
    -d "{\"title\":\"stolen\",\"status\":\"open\",\"repository_id\":\"${REPO_ID}\"}"
  AFTER=$(bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS \
    "http://127.0.0.1:4000/api/issues?repository_id=${REPO_ID}")
  ```
  Expect 403 and `BEFORE` == `AFTER` (no new issue id).
- **Repeat** for bookmarks `{"name":"stolen","repository_id":"..."}`, commits `{"sha":"deadbeef","message":"x","committed_at":"<iso>","repository_id":"..."}`, collaborators `{"subject_type":"user","subject_id":"<outsider>","granted_at":"<iso>","repository_id":"...","role_id":"<read-role>"}`, pull_requests if you have two refs.
- **Proof.** `/tmp/jutsu-verify/evidence/repo-authz-writes/` (403 + before/after lists).

## Gotchas

- Writes return 403 but still save ([T-68](https://linear.app/dous/issue/T-68/repo-writes-return-403-but-still-save)). `Authorize.authorize_repo` halts the conn; controllers ignore the halt and insert anyway. The expose is: status 403 and `GET /api/issues?repository_id=` (or bookmarks/commits/collaborators) showing a new row. A 403 alone is not a pass.
- Collaborator rows also drop `repository_id` / `role_id` ([T-75](https://linear.app/dous/issue/T-75/collaborators-drop-repo-and-role-and-every-collaborator-can-write)).
- Owner-path creates are a different feature.
