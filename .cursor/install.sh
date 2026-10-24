#!/usr/bin/env bash
set -euo pipefail

# Idempotent Cloud Agent bootstrap. Installs the versions pinned by this repo:
# Elixir 1.19.4 + OTP 28.2 (apps/api/Dockerfile), Bun 1.x (apps/web/Dockerfile),
# jj 0.27.0 (apps/api/Dockerfile), Playwright Chromium for verify-jutsu.
# Does not start servers, run migrations, or run tests.

ELIXIR_VERSION="1.19.4"
OTP_VERSION="28.2"
JJ_VERSION="0.27.0"
BUN_INSTALL="${BUN_INSTALL:-$HOME/.bun}"
ELIXIR_INSTALLS="${HOME}/.elixir-install/installs"

export DEBIAN_FRONTEND=noninteractive

need_sudo() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  else
    sudo -n "$@"
  fi
}

link_bin() {
  local src="$1"
  local name
  name="$(basename "$src")"
  if [ -x "$src" ]; then
    need_sudo ln -sfn "$src" "/usr/local/bin/${name}"
  fi
}

need_sudo apt-get update -y
need_sudo apt-get install -y --no-install-recommends \
  ca-certificates \
  curl \
  git \
  unzip \
  zip \
  xz-utils \
  build-essential \
  python3 \
  pkg-config \
  libssl-dev \
  libncurses-dev \
  libvips-dev \
  inotify-tools \
  openssh-client \
  postgresql \
  postgresql-contrib \
  redis-server \
  libnss3 \
  libnspr4 \
  libatk1.0-0t64 \
  libatk-bridge2.0-0t64 \
  libcups2t64 \
  libdrm2 \
  libxkbcommon0 \
  libxcomposite1 \
  libxdamage1 \
  libxfixes3 \
  libxrandr2 \
  libgbm1 \
  libasound2t64 \
  libpango-1.0-0 \
  libcairo2 \
  libx11-xcb1 \
  libxshmfence1

if ! command -v bun >/dev/null 2>&1; then
  curl -fsSL https://bun.sh/install | bash
fi
link_bin "${BUN_INSTALL}/bin/bun"
if [ -e "${BUN_INSTALL}/bin/bunx" ]; then
  link_bin "${BUN_INSTALL}/bin/bunx"
fi

if [ ! -x "${ELIXIR_INSTALLS}/elixir/${ELIXIR_VERSION}-otp-28/bin/elixir" ] || [ ! -x "${ELIXIR_INSTALLS}/otp/${OTP_VERSION}/bin/erl" ]; then
  curl -fsS -o /tmp/elixir-lang-install.sh https://elixir-lang.org/install.sh
  sh /tmp/elixir-lang-install.sh "elixir@${ELIXIR_VERSION}" "otp@${OTP_VERSION}"
fi
link_bin "${ELIXIR_INSTALLS}/otp/${OTP_VERSION}/bin/erl"
link_bin "${ELIXIR_INSTALLS}/otp/${OTP_VERSION}/bin/erlc"
link_bin "${ELIXIR_INSTALLS}/otp/${OTP_VERSION}/bin/escript"
link_bin "${ELIXIR_INSTALLS}/elixir/${ELIXIR_VERSION}-otp-28/bin/elixir"
link_bin "${ELIXIR_INSTALLS}/elixir/${ELIXIR_VERSION}-otp-28/bin/elixirc"
link_bin "${ELIXIR_INSTALLS}/elixir/${ELIXIR_VERSION}-otp-28/bin/iex"
link_bin "${ELIXIR_INSTALLS}/elixir/${ELIXIR_VERSION}-otp-28/bin/mix"

if ! command -v jj >/dev/null 2>&1; then
  tmpjj="$(mktemp -d)"
  curl -fsSL "https://github.com/jj-vcs/jj/releases/download/v${JJ_VERSION}/jj-v${JJ_VERSION}-x86_64-unknown-linux-musl.tar.gz" \
    | tar xzf - -C "$tmpjj"
  need_sudo install -m 0755 "$tmpjj/jj" /usr/local/bin/jj
  rm -rf "$tmpjj"
fi

if command -v mix >/dev/null 2>&1; then
  mix local.hex --force
  mix local.rebar --force
fi

if ! pg_isready -q; then
  bash "$(cd "$(dirname "$0")" && pwd)/start.sh"
fi
need_sudo -u postgres psql -v ON_ERROR_STOP=1 -c "ALTER USER postgres WITH PASSWORD 'postgres';"

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

bun install --frozen-lockfile

(
  cd apps/api
  mix deps.get
  mix deps.compile
  if [ ! -f priv/cert/selfsigned.pem ] || [ ! -f priv/cert/selfsigned_key.pem ]; then
    mix phx.gen.cert
  fi
)

(
  cd .cursor/skills/verify-jutsu
  if [ -f bun.lock ]; then
    bun install --frozen-lockfile
  else
    bun install
  fi
  bun x playwright install chromium
)

echo "jutsu install complete"
elixir -v
bun --version
jj --version
psql --version
redis-server --version
