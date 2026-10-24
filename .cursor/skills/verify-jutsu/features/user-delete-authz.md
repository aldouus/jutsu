# User delete authz

`DELETE /api/users/:id` is self or admin only.

## Sub-features

- `self-delete` a user may delete their own id.
- `admin-delete` seed admin may delete another user.
- `peer-delete` user A deleting user B is 403 and B can still log in.

## How to get to it (user POV)

- API only. No account-delete control in the web settings pages.

## Driving it with api.sh

Preconditions:

- Two throwaway users (do not delete the seed admin). Register `victim` and `attacker`, keep both tokens.

- **Peer delete (expose).**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - -X DELETE \
    "http://127.0.0.1:4000/api/users/${VICTIM_ID}" \
    -H "Authorization: Bearer ${ATTACKER_TOKEN}"
  ```
  Expect 403. Then login as victim still 200s. `GET /api/users/username/victim` still 200.
- **Self delete.** DELETE own id as victim. Expect 204. Login as victim then 401.
- **Proof.** `/tmp/jutsu-verify/evidence/user-delete-authz/`.

## Gotchas

- Any user can delete any other user ([T-67](https://linear.app/dous/issue/T-67/any-user-can-delete-any-other-user)). The peer-delete drive is the expose: 204 and the victim login 401s. `UserController.delete` has no self-or-admin check. Keep that journey.
- Do not use the seed admin as the victim.
