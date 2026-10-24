# Contributions graph

The contribution graph on a user profile.

## Sub-features

- `api` `GET /api/users/username/:username/contributions`.
- `ui` graph on `/{username}`.

## How to get to it (user POV)

- Open `/admin` (or any username). Graph sits on the profile page.

## Driving it with browser.mjs

Preconditions:

- User exists. Commits/issues that should count are optional (empty graph is still a render).

- **API.** `GET /api/users/username/admin/contributions` — 200 with a series payload (or empty days).
- **UI.** `goto /admin`. The graph is visible (cells / heading). Snapshot it.
- **Proof.** `/tmp/jutsu-verify/evidence/contributions-graph/`.

## Gotchas

- An empty series is a valid empty state. A missing element or 404 is a fail.
- Do not substitute the repo list on the profile for the graph.
