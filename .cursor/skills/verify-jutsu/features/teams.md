# Teams

Teams and team members are REST resources. There is no web teams page.

## Sub-features

- `team-crud` `/api/teams` create/list/show/update/delete.
- `team-members` `/api/team_members`.
- `team-as-owner` repositories may use `owner_team_id` instead of a user.

## How to get to it (user POV)

- API only. Profiles and create-repo UI always use the signed-in user as owner.

## Driving it with api.sh

Preconditions:

- `api.sh login` as admin.

- **Create.**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -X POST http://127.0.0.1:4000/api/teams \
    -H "Authorization: Bearer $(cat /tmp/jutsu-verify/run/access.token)" \
    -H "content-type: application/json" \
    -d '{"name":"Verify Team","slug":"verify-team"}'
  ```
- **Second view.** `GET /api/teams` lists the slug.
- **Proof.** `/tmp/jutsu-verify/evidence/teams/`.

## Gotchas

- No UI. A web screenshot cannot verify this feature.
- Request field names must match the OpenAPI schema in `apps/api`; if create fails, keep the journey and record the payload error.
- Seeds do not create teams.
