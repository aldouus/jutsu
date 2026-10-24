# Avatars

Upload and delete a user avatar against MinIO/R2.

## Sub-features

- `upload` `POST /api/users/:id/avatar` multipart.
- `delete` `DELETE /api/users/:id/avatar`.
- `show` public user payload / profile image updates.

## How to get to it (user POV)

- Profile settings avatar control.

## Driving it with api.sh

Preconditions:

- Needs secret: MinIO/R2 reachable (`localhost:9000` or configured bucket). Closest stub without the store: POST a small PNG and record the 5xx/error from the storage adapter.

- **Upload.**
  ```bash
  bash .cursor/skills/verify-jutsu/scripts/api.sh raw -sS -D - -X POST \
    "http://127.0.0.1:4000/api/users/${USER_ID}/avatar" \
    -H "Authorization: Bearer $(cat /tmp/jutsu-verify/run/access.token)" \
    -F "file=@/tmp/jutsu-verify/run/avatar.png"
  ```
  Expect 200 and a URL. Profile `/admin` shows the image.
- **Delete.** DELETE the same path. Profile falls back to the placeholder.
- **Proof.** `/tmp/jutsu-verify/evidence/avatars/`.

## Gotchas

- Needs secret: object storage. A failed POST without MinIO is the stub, not a proven upload. Do not mark the default avatar as a successful upload.
