# Storybook

Storybook builds and renders the web component stories.

## Sub-features

- `dev` `bun storybook` in `apps/web` on `:6006`.
- `build` `bun run build-storybook`.
- `stories` files under `apps/web/stories/` (72 stories at last count).

## How to get to it (user POV)

- Developer: `cd apps/web && bun storybook`. Not linked from the product chrome.

## Driving it with browser.mjs

Preconditions:

- `apps/web` deps installed. Port 6006 free.

- **Build.** `cd apps/web && bun run build-storybook`. Exit 0. Static files under `storybook-static/`.
- **Dev.** `bun storybook` (do not steal the verify web on :3000). `goto http://127.0.0.1:6006`. A story canvas renders.
- **Proof.** `/tmp/jutsu-verify/evidence/storybook/` (build log + screenshot of one story).

## Gotchas

- Product `bun run build` dies without `JWT_SECRET` (`lib/auth/jwt.ts`). Storybook may share that. Set `JWT_SECRET` in the env if the build asks; that is not a product-build pass.
- A passing `tsc` is not a Storybook render.
