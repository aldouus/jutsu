# Repository home

`/{owner}/{repo}` and `/{owner}/{repo}/{bookmark}` show the header, file panel, latest change, PRs, clone control, and star control.

## Sub-features

- `repo-header` shows owner/name and the bookmark selector.
- `repo-readme` / empty tree render in the file panel.
- `repo-tabs` expose `Code`, `PRs`, `Issues`, `Changes`, `Actions`, `Settings`.
- `repo-empty` is valid for a newly created repo with no commits.

## How to get to it (user POV)

- Follow a repo link from explore or a profile.
- Open `/admin/verify-demo` after creating that repo.

## Driving it with browser.mjs

Preconditions:

- `admin/verify-demo` exists (create it first).

- **Open.** `goto /admin/verify-demo`.
- **Tabs.** Buttons/labels `Code`, `PRs`, `Issues`, `Changes`, `Actions`, `Settings` are present.
- **Empty git.** A new repo has no commits; the empty tree is the correct state until git push.
- **Proof.** `/tmp/jutsu-verify/evidence/repo-home/`.

## Gotchas

- Seeds do not create repos. Home 404s until create-repository (or API create) has run.
- `/{owner}/{repo}/{bookmark}` needs a bookmark (usually `main`) that exists after the first push.
