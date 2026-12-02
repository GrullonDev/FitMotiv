#!/usr/bin/env bash
# FitMotiv first-time setup (Flutter client + Dart Frog backend in this same repo).
#
#   ./setup_env.sh            # idempotent: never overwrites existing env files
#   ./setup_env.sh --no-db    # skip starting PostgreSQL
#   DB_PORT=55433 ./setup_env.sh   # use another host port for PostgreSQL (default 5432)
#
# What it does:
#   1. Checks fvm (preferred) or flutter/dart, and installs the Flutter version pinned in .fvmrc.
#   2. Creates backend/.env from backend/.env.example (if missing) with a random JWT_SECRET
#      (file mode 0600; the secret never appears on a command line).
#   3. Starts PostgreSQL 16 with scripts/dev_db.sh (podman preferred, docker compatible).
#   4. Runs `pub get` for the app and the backend.
# The Flutter app needs no env file: it is configured with --dart-define (see README).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

START_DB=1
[[ "${1:-}" == "--no-db" ]] && START_DB=0

echo "FitMotiv setup"
echo "=============="

# 1. Toolchain ------------------------------------------------------------------
if command -v fvm >/dev/null 2>&1; then
  FLUTTER=(fvm flutter); DART=(fvm dart)
  echo "fvm found: $(fvm --version)"
  echo "Installing Flutter $(sed -n 's/.*"flutter": *"\([^"]*\)".*/\1/p' .fvmrc) from .fvmrc (no-op if already installed)..."
  fvm install
elif command -v flutter >/dev/null 2>&1; then
  FLUTTER=(flutter); DART=(dart)
  echo "warning: fvm not found; using flutter from PATH. Install fvm to match .fvmrc:" >&2
  echo "         brew tap leoafarias/fvm && brew install fvm   (or: dart pub global activate fvm)" >&2
else
  echo "error: neither fvm nor flutter is installed. See README.md > Requisitos." >&2
  exit 1
fi
"${FLUTTER[@]}" --version | head -n 4

# 2. Backend env ----------------------------------------------------------------
# DB_PORT: an explicitly supplied value (environment) wins; unset/empty keeps the default
# from backend/.env.example (5432). It is written to backend/.env and exported so
# scripts/dev_db.sh publishes PostgreSQL on the same host port the backend connects to.
REQUESTED_DB_PORT="${DB_PORT:-}"
if [[ -n "$REQUESTED_DB_PORT" ]]; then
  if ! [[ "$REQUESTED_DB_PORT" =~ ^[0-9]+$ ]] || (( 10#$REQUESTED_DB_PORT < 1 || 10#$REQUESTED_DB_PORT > 65535 )); then
    echo "error: DB_PORT must be a port number between 1 and 65535 (got: $REQUESTED_DB_PORT)" >&2
    exit 1
  fi
  REQUESTED_DB_PORT="$((10#$REQUESTED_DB_PORT))"
fi

if [[ ! -f backend/.env ]]; then
  (
    umask 077   # backend/.env and its temp file are created 0600, never world-readable
    if command -v openssl >/dev/null 2>&1; then
      # Pass the secret through the environment (ENVIRON), not argv, so `ps` cannot see it.
      FITMOTIV_JWT_SECRET="$(openssl rand -base64 64 | tr -d '\n')"
    else
      FITMOTIV_JWT_SECRET=""
      echo "warning: openssl not found, set JWT_SECRET in backend/.env manually before starting the server" >&2
    fi
    # Values go through the environment (ENVIRON), not argv, so `ps` cannot see the secret.
    FITMOTIV_JWT_SECRET="$FITMOTIV_JWT_SECRET" FITMOTIV_DB_PORT="$REQUESTED_DB_PORT" \
      awk '{
        if ($0 ~ /^JWT_SECRET=/ && ENVIRON["FITMOTIV_JWT_SECRET"] != "") print "JWT_SECRET=" ENVIRON["FITMOTIV_JWT_SECRET"]
        else if ($0 ~ /^DB_PORT=/ && ENVIRON["FITMOTIV_DB_PORT"] != "") print "DB_PORT=" ENVIRON["FITMOTIV_DB_PORT"]
        else print
      }' backend/.env.example > backend/.env.tmp
    mv backend/.env.tmp backend/.env
  )
  chmod 600 backend/.env
  echo "created: backend/.env (DB_PORT=$(grep -E '^DB_PORT=' backend/.env | tail -n 1 | cut -d= -f2-); other DB values use the local defaults)"
else
  echo "ok: backend/.env exists (left untouched)"
  if [[ -n "$REQUESTED_DB_PORT" ]]; then
    FILE_DB_PORT="$(grep -E '^DB_PORT=' backend/.env | tail -n 1 | cut -d= -f2- || true)"
    FILE_DB_PORT="${FILE_DB_PORT%\"}"; FILE_DB_PORT="${FILE_DB_PORT#\"}"
    if [[ "${FILE_DB_PORT:-5432}" != "$REQUESTED_DB_PORT" ]]; then
      echo "error: DB_PORT=$REQUESTED_DB_PORT was supplied but backend/.env has DB_PORT=${FILE_DB_PORT:-<empty, 5432>}." >&2
      echo "       The backend reads backend/.env, so the two would disagree. Edit DB_PORT in backend/.env" >&2
      echo "       (this script never overwrites it) or run without DB_PORT." >&2
      exit 1
    fi
  fi
  if ! grep -Eq '^JWT_SECRET=.+' backend/.env; then
    echo "warning: JWT_SECRET is empty in backend/.env. Generate one: openssl rand -base64 64 | tr -d '\\n'" >&2
  fi
fi

# 3. PostgreSQL -----------------------------------------------------------------
# Same port as backend/.env (the value above, or whatever the existing file says).
DB_PORT="$(grep -E '^DB_PORT=' backend/.env | tail -n 1 | cut -d= -f2- || true)"
DB_PORT="${DB_PORT%\"}"; DB_PORT="${DB_PORT#\"}"
export DB_PORT="${DB_PORT:-5432}"
echo "PostgreSQL host port: $DB_PORT"
if [[ $START_DB -eq 1 ]]; then
  if ! scripts/dev_db.sh up; then
    echo "warning: could not start PostgreSQL. Start it later with: scripts/dev_db.sh up" >&2
  fi
fi

# 4. Dependencies ---------------------------------------------------------------
echo "Installing Flutter dependencies..."
"${FLUTTER[@]}" pub get
echo "Installing backend dependencies..."
(cd backend && "${DART[@]}" pub get)

if ! command -v dart_frog >/dev/null 2>&1; then
  echo "note: Dart Frog CLI not found. Install the CI-pinned version with: ${DART[*]} pub global activate dart_frog_cli 1.2.14"
fi
echo "note: the dart_frog command runs with the 'dart' on your PATH (needs Dart >= 3.11; pinned: 3.14.0)."
echo "      To use the fvm-pinned SDK: (cd backend && fvm dart pub global run dart_frog_cli:dart_frog dev)"

cat <<'EOF'

Setup complete. Next steps:

  # Terminal 1 - backend on http://localhost:8080 (migrations + seeds run automatically)
  cd backend && dart_frog dev        # or: fvm dart pub global run dart_frog_cli:dart_frog dev
  curl http://localhost:8080/api/v1/health

  # Terminal 2 - Flutter app (API_URL defaults in debug: Android emulator http://10.0.2.2:8080,
  # iOS simulator http://localhost:8080). Physical device: pass your computer's LAN IP:
  fvm flutter run                                                # emulator / simulator
  fvm flutter run --dart-define=API_URL=http://192.168.1.20:8080 # physical device
  # See README.md "Configuración de la app" for --dart-define / --dart-define-from-file.

  # Before opening a PR
  scripts/ci_local.sh

EOF
