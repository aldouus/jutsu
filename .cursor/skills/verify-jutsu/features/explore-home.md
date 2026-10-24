# Explore home

Explore lists public repositories on `/` with owner avatars, star counts, and links into each repo.

## Sub-features

- `explore-heading` shows `Public Repositories`.
- `explore-empty` shows `No public repositories` when seeds have not created any.
- `explore-list` links each public repo as `/{owner}/{repo}`.
- `explore-error` shows `Unable to load repositories` when the API is down.

## How to get to it (user POV)

- Open `/`.
- Choose the bottom-bar control titled `Home`.

## Driving it with browser.mjs

Preconditions:

- Doctor is green.
- No public repositories exist after a fresh seed.

- **Open home.** Run `bun .cursor/skills/verify-jutsu/scripts/browser.mjs goto /`. The heading `Public Repositories` is visible.
- **Empty state.** Wait for `No public repositories`. The description says public repositories appear once created.
- **After a public repo exists.** Create one via [Create repository](./create-repository.md), then reopen `/`. The list contains a link whose name includes the repo.
- **Proof.** `snapshot` and `screenshot` to `/tmp/jutsu-verify/evidence/explore-home/`.

## Gotchas

- Seeds do not create repositories. An empty list is the correct first-run state.
- `Unable to load repositories` means the web process started before the API was usable. Re-run doctor.
- After creating a public repo, `/` can still show `No public repositories` because `cacheComponents` / `staleTimes.dynamic` (30s) cache the list. `/admin` lists the new repo immediately. Re-open `/` after the stale window or treat the profile list as the second view, not a skip of explore.
