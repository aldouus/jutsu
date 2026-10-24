#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)"
SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERIFY_ROOT="${JUTSU_VERIFY_ROOT:-/tmp/jutsu-verify}"
RUN_DIR="${VERIFY_ROOT}/run"
EVIDENCE_DIR="${VERIFY_ROOT}/evidence"
API_URL="${JUTSU_API_URL:-http://127.0.0.1:4000}"
WEB_URL="${JUTSU_WEB_URL:-http://127.0.0.1:3000}"
BROWSER_URL="${JUTSU_BROWSER_URL:-http://127.0.0.1:9317}"
SEED_EMAIL="${SEED_ADMIN_EMAIL:-admin@example.com}"
# .env.example uses password123, which zxcvbn rejects ("very common password").
SEED_PASSWORD="${SEED_ADMIN_PASSWORD:-JutsuAdmin-verify-9xKq}"
SEED_USERNAME="${SEED_ADMIN_USERNAME:-admin}"
JWT_SECRET="${JWT_SECRET:-dev_secret_change_me}"

mkdir -p "$RUN_DIR" "$EVIDENCE_DIR"

owned_pid() {
  local pidfile="$1"
  if [ -f "$pidfile" ]; then
    local pid
    pid="$(cat "$pidfile")"
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      echo "$pid"
      return 0
    fi
  fi
  return 1
}

port_pid() {
  local port="$1"
  ss -lntp 2>/dev/null | awk -v p=":${port}" '$4 ~ p"$" {print}' | sed -n 's/.*pid=\([0-9]*\).*/\1/p' | head -n1
}

require_our_port() {
  local port="$1"
  local pidfile="$2"
  local ours
  local owner
  ours="$(owned_pid "$pidfile" || true)"
  owner="$(port_pid "$port" || true)"
  if [ -n "$owner" ] && [ -n "$ours" ] && [ "$owner" != "$ours" ]; then
    # Phoenix/Next spawn children; accept if the listener is a descendant.
    if [ -n "$ours" ] && tr '\0' '\n' <"/proc/${owner}/status" 2>/dev/null | grep -q "^PPid:[[:space:]]*${ours}$"; then
      return 0
    fi
    local walk="$owner"
    while [ -n "$walk" ] && [ "$walk" != "0" ]; do
      if [ "$walk" = "$ours" ]; then
        return 0
      fi
      walk="$(awk '/^PPid:/ {print $2}' "/proc/${walk}/status" 2>/dev/null || true)"
    done
    echo "port ${port} is owned by pid ${owner}, not this verify run" >&2
    return 1
  fi
}
