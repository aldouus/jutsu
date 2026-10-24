# Create repository

A signed-in user creates a public or private repository from the bottom bar or their profile.

## Sub-features

- `create-open` opens the panel from `New repository`.
- `create-fields` collect `Repository name`, optional description, and `Public` / `Private`.
- `create-submit` saves with `Create repository` and routes to `/{owner}/{name}`.
- `create-cancel` closes via `Cancel` without a new repo.

## How to get to it (user POV)

- Bottom bar `New repository` on `/` when signed in.
- Own profile `New repository`.

## Driving it with browser.mjs

Preconditions:

- Signed in as `admin`.
- No repository named `verify-demo`.

- **Open.** `goto /`. `click --role button --name "New repository"`.
- **Fill.** `fill --placeholder "Repository name" --value verify-demo`. `fill --placeholder "Description (optional)" --value "Verification repo"`. Leave visibility `Public`.
- **Save.** `click --role button --name "Create repository"`. `wait --url "**/admin/verify-demo"`.
- **Second view.** Reopen `/`. Explore lists `verify-demo`. `GET /api/repositories/admin/verify-demo` returns the repo. A bare repo exists under `apps/api/priv/jj/repos/admin/verify-demo.git`.
- **Proof.** `/tmp/jutsu-verify/evidence/create-repository/`.

## Gotchas

- The button is absent when logged out. That is not a create failure.
- Name is required; empty submit toasts `Repository name is required`.
- Creating via `api.sh create-repo` is a second entry point, not a substitute for the panel.
- `url` is taken from the client and can escape the storage root or spoof another owner ([T-69](https://linear.app/dous/issue/T-69/repo-url-can-escape-the-storage-root)). Drive: [repo-create-namespace](./repo-create-namespace.md) (`url: "../../tmp/..."`, `url: "alice/spoofed"` as charlie). A matching `admin/verify-demo` create is not that check.
