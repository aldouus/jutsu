# Collaborators

Add a collaborator with a role; read vs write is enforced on API and git.

## Sub-features

- `add` `POST /api/repository_collaborators` with `repository_id`, `role_id`, `subject_id`.
- `list` `GET /api/repository_collaborators?repository_id=`.
- `read-role` collaborator with `read` can fetch, cannot push.
- `write-role` `developer` / `maintainer` can push.

## How to get to it (user POV)

- No collaborators UI. API only.

## Driving it with api.sh

Preconditions:

- Owner repo + a second user. Read-role id from `GET /api/roles` (`name=read`, `scope=repo`).

- **Add.**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - -X POST http://127.0.0.1:4000/api/repository_collaborators \
    -H "Authorization: Bearer ${OWNER_TOKEN}" \
    -H "content-type: application/json" \
    -d "{\"subject_type\":\"user\",\"subject_id\":\"${USER_B}\",\"granted_at\":\"$(date -u +%Y-%m-%dT%H:%M:%SZ)\",\"repository_id\":\"${REPO_ID}\",\"role_id\":\"${READ_ROLE}\"}"
  ```
  Expect 201. GET list shows `repository_id` and `role_id` populated.
- **Read vs write.** As user B: `GET /api/repositories/{owner}/{name}` 200. `POST /api/issues` 403 and no row. Git fetch ok; `git-receive-pack` 403.
- **Proof.** `/tmp/jutsu-verify/evidence/collaborators/`.

## Gotchas

- Collaborators drop repo and role, and every collaborator can write ([T-75](https://linear.app/dous/issue/T-75/collaborators-drop-repo-and-role-and-every-collaborator-can-write)). The add drive is the expose: 201 with `repository_id`/`role_id` null. A later write by that user succeeding is the second half.
- Combined with [T-68](https://linear.app/dous/issue/T-68/repo-writes-return-403-but-still-save): outsider add can 403 and still insert a null-repo row.
- A 201 count is not a working ACL.
