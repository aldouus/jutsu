# Teams UI

Team and member management in the web app.

## Sub-features

- `team-list` / `team-create` / `team-members` pages.
- DAL `lib/dal/accounts/team.ts` and `lib/dal/rbac/*`.

## How to get to it (user POV)

- There is no route. Generated DAL is never mounted.

## Driving it with browser.mjs

Preconditions:

- Signed in.

- **Hunt routes.** `goto /teams`, `/settings/teams`, `/admin/teams`. Record whatever renders (404, login, or a real page).
- **API still works.** `POST /api/teams` as admin is [Teams](./teams.md), not this UI.
- **Proof.** `/tmp/jutsu-verify/evidence/teams-ui/` (404 / missing-nav snapshot).

## Gotchas

- No UI. DAL generated, never mounted. The drive is the expose: those URLs are not a teams app. A successful `/api/teams` create is not a web proof.
- Non-admin API remains 403 (admin-only). That is the REST surface, not a page.
