#!/usr/bin/env bash
# FitMotiv first-time setup (Flutter client + Dart Frog backend in this same repo).
#
#   ./setup_env.sh            # idempotent: never overwrites existing env files
#   ./setup_env.sh --no-db    # skip starting PostgreSQL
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
if [[ ! -f backend/.env ]]; then
  (
    umask 077   # backend/.env and its temp file are created 0600, never world-readable
    if command -v openssl >/dev/null 2>&1; then
      # Pass the secret through the environment (ENVIRON), not argv, so `ps` cannot see it.
      FITMOTIV_JWT_SECRET="$(openssl rand -base64 64 | tr -d '\n')" \
        awk '{ if ($0 ~ /^JWT_SECRET=/) print "JWT_SECRET=" ENVIRON["FITMOTIV_JWT_SECRET"]; else print }' \
        backend/.env.example > backend/.env.tmp
      mv backend/.env.tmp backend/.env
      echo "created: backend/.env (random JWT_SECRET generated; DB values use the local defaults)"
    else
      cat backend/.env.example > backend/.env
      echo "created: backend/.env -- openssl not found, set JWT_SECRET manually before starting the server" >&2
    fi
  )
  chmod 600 backend/.env
else
  echo "ok: backend/.env exists (left untouched)"
  if ! grep -Eq '^JWT_SECRET=.+' backend/.env; then
    echo "warning: JWT_SECRET is empty in backend/.env. Generate one: openssl rand -base64 64 | tr -d '\\n'" >&2
  fi
fi

# 3. PostgreSQL -----------------------------------------------------------------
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
  echo "note: Dart Frog CLI not found. Install it with: ${DART[*]} pub global activate dart_frog_cli"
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
