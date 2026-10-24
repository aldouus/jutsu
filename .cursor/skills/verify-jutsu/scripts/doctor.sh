#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"

fail=0
check() {
  local name="$1"
  shift
  if "$@"; then
    echo "ok  ${name}"
  else
    echo "fail ${name}"
    fail=1
  fi
}

check "launch marker" test -f "${RUN_DIR}/launched"
check "api pid" owned_pid "${RUN_DIR}/api.pid" >/dev/null
check "web pid" owned_pid "${RUN_DIR}/web.pid" >/dev/null
check "browser pid" owned_pid "${RUN_DIR}/browser.pid" >/dev/null

api_json="$(curl -fsS "${API_URL}/api/health" || true)"
check "api health" bash -c "printf '%s' '$api_json' | grep -q 'Jutsu API is LIVE'"
check "api ping" curl -fsS "${API_URL}/api/health/ping" >/dev/null
check "web login" curl -fsS "${WEB_URL}/login" >/dev/null
check "browser harness" curl -fsS "${BROWSER_URL}/health" >/dev/null
check "postgres" pg_isready -q
check "redis" redis-cli ping >/dev/null

if ! require_our_port 4000 "${RUN_DIR}/api.pid"; then
  echo "fail api port ownership"
  fail=1
else
  echo "ok  api port ownership"
fi
if ! require_our_port 3000 "${RUN_DIR}/web.pid"; then
  echo "fail web port ownership"
  fail=1
else
  echo "ok  web port ownership"
fi

login="$(curl -sS -o /tmp/jutsu-doctor-login.json -w "%{http_code}" \
  -X POST "${API_URL}/api/auth/login" \
  -H "content-type: application/json" \
  -d "{\"email\":\"${SEED_EMAIL}\",\"password\":\"${SEED_PASSWORD}\"}")"
if [ "$login" = "200" ] && grep -q access_token /tmp/jutsu-doctor-login.json; then
  echo "ok  seed admin login"
else
  echo "fail seed admin login (http ${login})"
  fail=1
fi

if [ "$fail" -ne 0 ]; then
  echo "doctor: instance is not worth driving"
  exit 1
fi
echo "doctor: instance is worth driving"
