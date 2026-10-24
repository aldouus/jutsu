# Stars

Signed-in users star and unstar a repository from the repo bottom bar.

## Sub-features

- `star-add` clicks `Star` and the label becomes `Starred`.
- `star-remove` clicks `Starred` and the label returns to `Star`.
- `star-count` on explore increments for public repos.

## How to get to it (user POV)

- Repo bottom bar `Star` / `Starred`.

## Driving it with browser.mjs

Preconditions:

- Signed in. Repo exists. Currently unstarred.

- **Open repo.** `goto /admin/verify-demo`.
- **Star.** `click --role button --name Star`. The control reads `Starred`.
- **Second view.** `GET /api/repository_stars/me` (or explore star count) includes the repo.
- **Unstar.** `click --role button --name Starred`. Label is `Star` again.
- **Proof.** `/tmp/jutsu-verify/evidence/stars/`.

## Gotchas

- Optimistic UI can flip the label before the API succeeds. Re-open the repo before treating it as persisted.
- Logged-out starring is not offered as a working path.
- Star controller runs a read after `Authorize` halt ([T-68](https://linear.app/dous/issue/T-68/repo-writes-return-403-but-still-save)). After `Star`, confirm `GET /api/repository_stars/me` — do not trust the label alone.
