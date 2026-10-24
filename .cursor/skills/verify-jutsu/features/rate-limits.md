# Rate limits

Per-user vs per-IP limits. `X-Forwarded-For` from untrusted peers is ignored.

## Sub-features

- `unauth-ip` anonymous API: 30 / minute / IP (`IpRateLimit`).
- `auth-user` authenticated: 300 / minute / user id.
- `login` / `register` / `refresh` dedicated plugs.
- `xff` a spoofed `X-Forwarded-For` must not reset the bucket.

## How to get to it (user POV)

- Invisible until 429. No settings page.

## Driving it with api.sh

Preconditions:

- Rate limiting is on (`:rate_limit, disabled` is false in this env). Do not disable it.

- **Unauth burst.**
  ```bash
  for i in $(seq 1 40); do
    curl -sS -o /dev/null -w "%{http_code}\n" http://127.0.0.1:4000/api/health
  done
  ```
  Expect some 429 after the IP cap, or record that `/api/health` is excluded.
- **XFF spoof (expose).** Repeat the burst with `-H "X-Forwarded-For: 203.0.113.$i"` rotating the header. If 429 never appears, the plug trusted XFF and split the bucket.
- **Auth vs IP.** Login, then burst `/api/auth/me`. Must use the user bucket (higher cap), not a new IP bucket per request.
- **Proof.** `/tmp/jutsu-verify/evidence/rate-limits/` (status columns).

## Gotchas

- Rate limits run before auth and trust `X-Forwarded-For` ([T-80](https://linear.app/dous/issue/T-80/rate-limits-run-before-auth-and-trust-x-forwarded-for)). The rotating-XFF drive is the expose: more than 30 unauthenticated 200s in a minute. Do not turn limiting off to make the burst pass.
- Test-env disabling belongs to [T-83](https://linear.app/dous/issue/T-83/test-suite-is-red-and-ci-never-runs-it), not this journey.
- A single 200 on `/api/health` is not a limit proof.
