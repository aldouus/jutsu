#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=common.sh
source "${SCRIPT_DIR}/common.sh"

cmd="${1:-}"
shift || true

token_file="${RUN_DIR}/access.token"
auth_header() {
  if [ -f "$token_file" ]; then
    echo "Authorization: Bearer $(cat "$token_file")"
  fi
}

case "$cmd" in
  health)
    curl -fsS "${API_URL}/api/health"
    echo
    ;;
  ping)
    curl -fsS "${API_URL}/api/health/ping"
    echo
    ;;
  login)
    email="${1:-$SEED_EMAIL}"
    password="${2:-$SEED_PASSWORD}"
    curl -fsS -X POST "${API_URL}/api/auth/login" \
      -H "content-type: application/json" \
      -d "{\"email\":\"${email}\",\"password\":\"${password}\"}" \
      | tee "${RUN_DIR}/login.json"
    echo
    python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["access_token"])' \
      "${RUN_DIR}/login.json" >"$token_file"
    ;;
  register)
    curl -fsS -X POST "${API_URL}/api/auth/register" \
      -H "content-type: application/json" \
      -d "$1"
    echo
    ;;
  me)
    curl -fsS "${API_URL}/api/auth/me" -H "$(auth_header)"
    echo
    ;;
  create-repo)
    name="$1"
    visibility="${2:-public}"
    description="${3:-}"
    curl -fsS -X POST "${API_URL}/api/repositories" \
      -H "content-type: application/json" \
      -H "$(auth_header)" \
      -d "{\"name\":\"${name}\",\"visibility\":\"${visibility}\",\"url\":\"${SEED_USERNAME}/${name}\",\"description\":\"${description}\"}"
    echo
    ;;
  git-refs)
    owner="$1"
    repo="$2"
    curl -sS -D - "${API_URL}/${owner}/${repo}/info/refs?service=git-upload-pack" -o "${EVIDENCE_DIR}/git-refs.body"
    ;;
  connect-ping)
    curl -sS -D - -X POST "${API_URL}/api/actions/ping.v1.PingService/Ping" \
      -H "content-type: application/proto" \
      --data-binary ""
    echo
    ;;
  mailbox)
    curl -fsS "${API_URL}/dev/mailbox"
    echo
    ;;
  raw)
    curl -sS "$@"
    echo
    ;;
  *)
    echo "usage: api.sh <health|ping|login|register|me|create-repo|git-refs|connect-ping|mailbox|raw>" >&2
    exit 2
    ;;
esac
