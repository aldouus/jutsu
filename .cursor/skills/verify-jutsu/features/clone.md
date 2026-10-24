# Clone

The repo `Code` clone control shows HTTPS and SSH clone URLs.

## Sub-features

- `clone-open` opens the clone dropdown from `Code`.
- `clone-https` shows `https://{host}/{owner}/{repo}.git`.
- `clone-ssh` shows `git@{host}:{owner}/{repo}.git`.

## How to get to it (user POV)

- On a repo page, open the `Code` clone control (not the `Code` tab).

## Driving it with browser.mjs

Preconditions:

- Repo `admin/verify-demo` exists.

- **Open repo.** `goto /admin/verify-demo`.
- **Open clone.** `click --role button --name Code` on the clone dropdown (the header control, not the bottom-bar tab).
- **Tabs.** Choose `HTTPS` then `SSH`. Both URLs contain `admin/verify-demo`.
- **Proof.** Screenshot of the open dropdown. Confirm URLs match `NEXT_PUBLIC_APP_URL` (`http://localhost:3000` in this skill).

## Gotchas

- Default `NEXT_PUBLIC_APP_URL` in code is `http://jutsu.local` if launch did not set it. Launch sets `http://127.0.0.1:3000`.
- Bottom-bar `Code` is the repo home tab, not the clone dropdown.
- Clone URL display is not a substitute for a working [Git HTTP](./git-http.md) fetch.
