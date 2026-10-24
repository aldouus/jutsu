#!/usr/bin/env bash
set -euo pipefail

# Per-boot daemons for Cloud Agents. Starts Postgres and Redis only.
# API and web are launched by the verify-jutsu skill when a proof run needs them.

need_sudo() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  else
    sudo -n "$@"
  fi
}

if ! pg_isready -q; then
  need_sudo service postgresql start
fi
until pg_isready -q; do
  sleep 1
done
need_sudo -u postgres psql -v ON_ERROR_STOP=1 -c "ALTER USER postgres WITH PASSWORD 'postgres';" >/dev/null

if ! redis-cli ping >/dev/null 2>&1; then
  need_sudo service redis-server start
fi
until redis-cli ping >/dev/null 2>&1; do
  sleep 1
done

echo "jutsu start ready: postgres and redis"
