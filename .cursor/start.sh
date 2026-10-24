#!/usr/bin/env bash
set -euo pipefail

# Per-boot daemons for Cloud Agents. Starts Postgres and Redis only.
# API and web are launched by the verify-jutsu skill when a proof run needs them.
# This image's policy-rc.d blocks `service`; start the binaries directly.

need_sudo() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  else
    sudo -n "$@"
  fi
}

if ! pg_isready -q; then
  if command -v pg_ctlcluster >/dev/null 2>&1; then
    need_sudo pg_ctlcluster 16 main start || need_sudo pg_ctlcluster "$(ls /etc/postgresql | head -n1)" main start
  elif [ -x /usr/lib/postgresql/16/bin/pg_ctl ]; then
    need_sudo -u postgres /usr/lib/postgresql/16/bin/pg_ctl -D /var/lib/postgresql/16/main -l /var/log/postgresql/postgresql-16-main.log start
  else
    need_sudo service postgresql start
  fi
fi
until pg_isready -q; do
  sleep 1
done
need_sudo -u postgres psql -v ON_ERROR_STOP=1 -c "ALTER USER postgres WITH PASSWORD 'postgres';" >/dev/null

if ! redis-cli ping >/dev/null 2>&1; then
  if [ -f /etc/redis/redis.conf ]; then
    need_sudo redis-server /etc/redis/redis.conf --daemonize yes
  else
    need_sudo redis-server --daemonize yes
  fi
fi
until redis-cli ping >/dev/null 2>&1; do
  sleep 1
done

echo "jutsu start ready: postgres and redis"
