#!/usr/bin/env bash
# Create the git-ignored runtime files that stack definitions expect.
#
# Stack files mount or load local state (webhook relay keys, Prometheus
# credentials, Traefik ACME storage). None of that belongs in git, but
# `docker compose config` and `docker stack config` refuse to render a stack
# when a referenced env_file or bind-mount source is missing. CI and local
# `make prepare` call this script so validation sees the same shape as a real
# deployment without ever committing a credential.
#
# Existing files are never overwritten.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

created=0

make_file() {
  local path="$1"
  local content="${2-}"
  if [ -e "$path" ]; then
    return
  fi
  mkdir -p "$(dirname "$path")"
  printf '%s\n' "$content" >"$path"
  # Traefik refuses to start when acme.json is group/world readable.
  chmod 600 "$path"
  echo "created $path"
  created=$((created + 1))
}

make_file .env.stack ""
make_file webhookrelay/.env/bitbucket.env "# RELAY_KEY=... (webhookrelay tunnel credentials)"
make_file webhookrelay/.env/github.env "# RELAY_KEY=... (webhookrelay tunnel credentials)"
make_file linkedin_recruiter/.env "# Copy values from linkedin_recruiter/.env.example"
make_file traefik/letsencrypt/acme.json "{}"
make_file prometheus/config/prometheus-token "REPLACE_WITH_VAULT_TOKEN"

if [ "$created" -eq 0 ]; then
  echo "runtime files already present"
fi
