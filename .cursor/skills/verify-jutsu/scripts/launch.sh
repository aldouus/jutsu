#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"

if [ -f "${RUN_DIR}/launched" ]; then
  echo "verify run already launched at ${VERIFY_ROOT}; refuse to double-drive" >&2
  exit 1
fi

for port in 3000 4000 9317; do
  owner="$(port_pid "$port" || true)"
  if [ -n "$owner" ]; then
    echo "port ${port} already in use by pid ${owner}; refuse to share a running instance" >&2
    exit 1
  fi
done

if ! pg_isready -q; then
  if [ -x "${ROOT}/.cursor/start.sh" ]; then
    bash "${ROOT}/.cursor/start.sh"
  else
    echo "postgres is down; start it with bash .cursor/start.sh" >&2
    exit 1
  fi
fi
if ! redis-cli ping >/dev/null 2>&1; then
  bash "${ROOT}/.cursor/start.sh"
fi

if [ ! -f "${ROOT}/apps/api/.env" ]; then
  cp "${ROOT}/apps/api/.env.example" "${ROOT}/apps/api/.env"
fi
# Keep the seed password in .env so dotenvy does not restore password123.
if grep -q '^SEED_ADMIN_PASSWORD=' "${ROOT}/apps/api/.env"; then
  sed -i "s/^SEED_ADMIN_PASSWORD=.*/SEED_ADMIN_PASSWORD=${SEED_PASSWORD}/" "${ROOT}/apps/api/.env"
else
  printf '\nSEED_ADMIN_PASSWORD=%s\n' "$SEED_PASSWORD" >>"${ROOT}/apps/api/.env"
fi
if ! grep -q '^SEED_ADMIN=true' "${ROOT}/apps/api/.env"; then
  printf '\nSEED_ADMIN=true\n' >>"${ROOT}/apps/api/.env"
fi

export MIX_ENV=dev
export SEED_ADMIN=true
export SEED_ADMIN_EMAIL="$SEED_EMAIL"
export SEED_ADMIN_PASSWORD="$SEED_PASSWORD"
export SEED_ADMIN_FIRST_NAME="${SEED_ADMIN_FIRST_NAME:-Admin}"
export SEED_ADMIN_LAST_NAME="${SEED_ADMIN_LAST_NAME:-User}"
export SEED_ADMIN_USERNAME="$SEED_USERNAME"
export JWT_SECRET
export JWT_ISSUER="${JWT_ISSUER:-jutsu}"
export REDIS_URL="${REDIS_URL:-redis://localhost:6379}"
export DATABASE_URL="${DATABASE_URL:-ecto://postgres:postgres@localhost/jutsu_dev}"
export NEXT_PUBLIC_API_URL="${NEXT_PUBLIC_API_URL:-http://127.0.0.1:4000/api}"
export NEXT_PUBLIC_APP_URL="${NEXT_PUBLIC_APP_URL:-http://127.0.0.1:3000}"

# Keep web JWT verification aligned with the API process, including .env.example.
if grep -q '^JWT_SECRET=' "${ROOT}/apps/api/.env"; then
  JWT_SECRET="$(grep '^JWT_SECRET=' "${ROOT}/apps/api/.env" | head -n1 | cut -d= -f2-)"
  export JWT_SECRET
fi

(
  cd "${ROOT}/apps/api"
  mix deps.get
  if [ ! -f priv/cert/selfsigned.pem ] || [ ! -f priv/cert/selfsigned_key.pem ]; then
    mix phx.gen.cert
  fi
  mix ecto.create
  mix ecto.migrate
  mix run priv/repo/seeds.exs
)

nohup env JWT_SECRET="$JWT_SECRET" JWT_ISSUER="$JWT_ISSUER" REDIS_URL="$REDIS_URL" \
  SEED_ADMIN=true \
  bash -lc "cd '${ROOT}/apps/api' && mix phx.server" \
  >"${RUN_DIR}/api.log" 2>&1 &
echo $! >"${RUN_DIR}/api.pid"

nohup env JWT_SECRET="$JWT_SECRET" \
  API_URL="http://127.0.0.1:4000/api" \
  NEXT_PUBLIC_API_URL="http://127.0.0.1:4000/api" \
  NEXT_PUBLIC_APP_URL="http://127.0.0.1:3000" \
  bash -lc "cd '${ROOT}/apps/web' && bun dev --hostname 127.0.0.1 --port 3000" \
  >"${RUN_DIR}/web.log" 2>&1 &
echo $! >"${RUN_DIR}/web.pid"

ready=0
for _ in $(seq 1 90); do
  if curl -fsS "${API_URL}/api/health" >/dev/null 2>&1 && curl -fsS "${WEB_URL}/login" >/dev/null 2>&1; then
    ready=1
    break
  fi
  sleep 2
done
if [ "$ready" -ne 1 ]; then
  echo "api/web did not become ready; see ${RUN_DIR}/api.log and ${RUN_DIR}/web.log" >&2
  exit 1
fi

health="$(curl -fsS "${API_URL}/api/health")"
if ! echo "$health" | grep -q "Jutsu API is LIVE"; then
  echo "api health was not usable: ${health}" >&2
  exit 1
fi

nohup bun "${SKILL_DIR}/scripts/browser-server.mjs" \
  >"${RUN_DIR}/browser.log" 2>&1 &
echo $! >"${RUN_DIR}/browser.pid"

for _ in $(seq 1 30); do
  if curl -fsS "${BROWSER_URL}/health" >/dev/null 2>&1; then
    date -u +"%Y-%m-%dT%H:%M:%SZ" >"${RUN_DIR}/launched"
    echo "ready: web ${WEB_URL} api ${API_URL} browser ${BROWSER_URL}"
    echo "seed: ${SEED_EMAIL} / ${SEED_PASSWORD}"
    echo "evidence: ${EVIDENCE_DIR}"
    exit 0
  fi
  sleep 1
done

echo "browser harness did not start; see ${RUN_DIR}/browser.log" >&2
exit 1
