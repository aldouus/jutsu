# User profile

A public profile at `/:username` shows the contribution graph and that user's repositories.

## Sub-features

- `profile-public` renders another user's `/:username`.
- `profile-own` adds `New repository` and `Settings` when the viewer is the owner.
- `profile-repos` lists repositories owned by the user.

## How to get to it (user POV)

- Choose the avatar, then `Profile`.
- Open `/admin` for the seed user.
- Follow an owner link from explore.

## Driving it with browser.mjs

Preconditions:

- Signed in as admin, or viewing `/admin` logged out.

- **Open.** `goto /admin`.
- **Identity.** The username `admin` is visible.
- **Own-profile actions.** When signed in as admin, `New repository` and `Settings` are present.
- **Proof.** Snapshot/screenshot `/tmp/jutsu-verify/evidence/user-profile/`.

## Gotchas

- Seeds create the admin user but no repos, so the repo list can be empty.
- `/settings/profile` is a different feature.
- Graph render: [contributions-graph](./contributions-graph.md). Do not treat the repo list as the graph.
