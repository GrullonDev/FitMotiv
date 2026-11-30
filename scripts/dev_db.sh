#!/usr/bin/env bash
# Start/stop the local PostgreSQL 16 used by the FitMotiv backend.
#
#   scripts/dev_db.sh up       # start (creates the volume on first run)
#   scripts/dev_db.sh status   # show container state + pg_isready
#   scripts/dev_db.sh down     # stop and remove the container (data volume is kept)
#   scripts/dev_db.sh reset    # down + delete the data volume (DESTROYS local DB data)
#
# Order of preference:
#   1. podman compose   (needs a compose provider: podman-compose or docker-compose)
#   2. docker compose
#   3. plain `podman run` / `docker run` with the same settings as backend/docker-compose.yml
#
# Values come from your shell or backend/.env, falling back to the backend Env defaults,
# so the container always matches what the backend connects to.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BACKEND="$ROOT/backend"
CONTAINER=fitmotiv-db
VOLUME=fitmotiv_pgdata
IMAGE=docker.io/library/postgres:16-alpine

# Read KEY from backend/.env without sourcing it (no code execution from the file).
env_value() {
  local key="$1" default="$2" line=""
  if [[ -f "$BACKEND/.env" ]]; then
    line="$(grep -E "^${key}=" "$BACKEND/.env" | tail -n 1 || true)"
  fi
  local value="${line#*=}"
  value="${value%\"}"; value="${value#\"}"
  if [[ -z "$line" || -z "$value" ]]; then
    echo "$default"
  else
    echo "$value"
  fi
}

DB_PORT="${DB_PORT:-$(env_value DB_PORT 5432)}"
DB_NAME="${DB_NAME:-$(env_value DB_NAME fitmotiv)}"
DB_USER="${DB_USER:-$(env_value DB_USER fitmotiv_user)}"
DB_PASSWORD="${DB_PASSWORD:-$(env_value DB_PASSWORD fitmotiv_dev_password)}"

ENGINE=""
COMPOSE=""
detect() {
  if command -v podman >/dev/null 2>&1; then
    ENGINE=podman
    if podman compose version >/dev/null 2>&1; then COMPOSE="podman compose"; fi
  elif command -v docker >/dev/null 2>&1; then
    ENGINE=docker
    if docker compose version >/dev/null 2>&1; then COMPOSE="docker compose"; fi
  else
    echo "error: neither podman nor docker is installed." >&2
    echo "       Install Podman (https://podman.io) and run: podman machine init && podman machine start" >&2
    exit 1
  fi
  if ! $ENGINE info >/dev/null 2>&1; then
    echo "error: cannot reach $ENGINE." >&2
    [[ "$ENGINE" == podman ]] && echo "       On macOS/Windows run: podman machine start" >&2
    exit 1
  fi
}

wait_ready() {
  echo "Waiting for PostgreSQL on 127.0.0.1:${DB_PORT} ..."
  for _ in $(seq 1 30); do
    # -h 127.0.0.1 (TCP): on first start the image runs a temporary init server that only
    # listens on the unix socket, so a TCP check is not fooled by it.
    if $ENGINE exec "$CONTAINER" pg_isready -h 127.0.0.1 -p 5432 -U "$DB_USER" -d "$DB_NAME" >/dev/null 2>&1; then
      echo "PostgreSQL is ready: postgres://${DB_USER}@127.0.0.1:${DB_PORT}/${DB_NAME}"
      return 0
    fi
    sleep 1
  done
  echo "error: PostgreSQL did not become ready in 30s. Logs: $ENGINE logs $CONTAINER" >&2
  return 1
}

up() {
  if [[ -n "$COMPOSE" ]]; then
    echo "Using: $COMPOSE (backend/docker-compose.yml)"
    (cd "$BACKEND" && DB_PORT="$DB_PORT" DB_NAME="$DB_NAME" DB_USER="$DB_USER" DB_PASSWORD="$DB_PASSWORD" $COMPOSE up -d)
  else
    echo "No compose provider found for $ENGINE; using plain '$ENGINE run' with the same settings."
    if $ENGINE container exists "$CONTAINER" >/dev/null 2>&1 || $ENGINE inspect "$CONTAINER" >/dev/null 2>&1; then
      # The host port is fixed when the container is created: refuse to report a port it is not using.
      local bound
      bound="$($ENGINE inspect --format '{{json .HostConfig.PortBindings}}' "$CONTAINER" 2>/dev/null \
        | sed -n 's/.*"HostPort": *"\([0-9]*\)".*/\1/p' | head -n 1)"
      if [[ -n "$bound" && "$bound" != "$DB_PORT" ]]; then
        echo "error: existing container $CONTAINER is bound to host port $bound, but DB_PORT=$DB_PORT." >&2
        echo "       Either set DB_PORT=$bound, or recreate it on the new port (the data volume is kept):" >&2
        echo "         scripts/dev_db.sh down && scripts/dev_db.sh up" >&2
        exit 1
      fi
      $ENGINE start "$CONTAINER" >/dev/null
    else
      $ENGINE volume inspect "$VOLUME" >/dev/null 2>&1 || $ENGINE volume create "$VOLUME" >/dev/null
      $ENGINE run -d --name "$CONTAINER" --restart unless-stopped \
        -p "127.0.0.1:${DB_PORT}:5432" \
        -e POSTGRES_DB="$DB_NAME" -e POSTGRES_USER="$DB_USER" -e POSTGRES_PASSWORD="$DB_PASSWORD" \
        -v "$VOLUME:/var/lib/postgresql/data" \
        "$IMAGE" >/dev/null
    fi
  fi
  wait_ready
}

down() {
  if [[ -n "$COMPOSE" ]]; then
    (cd "$BACKEND" && $COMPOSE down)
  else
    $ENGINE rm -f "$CONTAINER" >/dev/null 2>&1 || true
  fi
  echo "Stopped $CONTAINER (data volume kept)."
}

reset() {
  if [[ -n "$COMPOSE" ]]; then
    (cd "$BACKEND" && $COMPOSE down -v)
  else
    $ENGINE rm -f "$CONTAINER" >/dev/null 2>&1 || true
    $ENGINE volume rm "$VOLUME" >/dev/null 2>&1 || true
  fi
  echo "Removed $CONTAINER and its data volume."
}

status() {
  $ENGINE ps -a --filter "name=$CONTAINER"
  $ENGINE exec "$CONTAINER" pg_isready -h 127.0.0.1 -p 5432 -U "$DB_USER" -d "$DB_NAME" 2>/dev/null || echo "not ready"
}

cmd="${1:-}"
case "$cmd" in
  up|down|status) detect; "$cmd" ;;
  reset)
    detect
    if [[ "${2:-}" != "--yes" ]]; then
      read -r -p "This deletes ALL local FitMotiv DB data. Continue? [y/N] " ans
      [[ "$ans" == "y" || "$ans" == "Y" ]] || { echo "Aborted."; exit 1; }
    fi
    reset ;;
  *) sed -n '2,15p' "$0"; exit 1 ;;
esac
