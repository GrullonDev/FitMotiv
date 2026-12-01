#!/usr/bin/env bash
# Run the same checks as .github/workflows/ci.yml on your machine.
#
#   scripts/ci_local.sh                 # backend + flutter checks (no builds, no DB smoke test)
#   scripts/ci_local.sh backend         # backend only
#   scripts/ci_local.sh flutter         # flutter only
#   scripts/ci_local.sh all --smoke     # also build the backend and hit /api/v1/health (needs a DB)
#   scripts/ci_local.sh all --android   # also build the Android debug APK (default-flavor dev)
#   scripts/ci_local.sh all --ios       # also build the iOS simulator app (macOS + Xcode only)
#
# DB-backed backend tests and --smoke use the standard backend env vars
# (DB_HOST, DB_PORT, DB_NAME, DB_USER, DB_PASSWORD, JWT_SECRET) from your shell,
# falling back to backend/.env. Start a DB first with: scripts/dev_db.sh up
# Backend DB integration tests run only if TEST_DB_NAME (+ TEST_DB_HOST/PORT/USER/PASSWORD) is
# exported. They DROP the public schema of that database: point them at a disposable DB only.
# SMOKE_PORT (default 8080) sets the port of the --smoke server.
#
# Uses `fvm flutter` / `fvm dart` when fvm is installed (version pinned in .fvmrc),
# otherwise `flutter` / `dart` from PATH. Every step runs even if an earlier one fails;
# the summary at the end lists each step and the script exits 1 if any failed.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

TARGET="all"
SMOKE=0; ANDROID=0; IOS=0
SMOKE_PORT="${SMOKE_PORT:-8080}"
for arg in "$@"; do
  case "$arg" in
    all|backend|flutter) TARGET="$arg" ;;
    --smoke) SMOKE=1 ;;
    --android) ANDROID=1 ;;
    --ios) IOS=1 ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown argument: $arg" >&2; exit 2 ;;
  esac
done

if command -v fvm >/dev/null 2>&1 && [[ -f .fvmrc ]]; then
  FLUTTER=(fvm flutter); DART=(fvm dart)
else
  FLUTTER=(flutter); DART=(dart)
fi

RESULTS=()
FAILED=0
step() {
  local name="$1"; shift
  echo ""
  echo "==> $name"
  echo "    \$ $*"
  if "$@"; then
    RESULTS+=("PASS  $name")
  else
    RESULTS+=("FAIL  $name")
    FAILED=1
  fi
}
skip() { RESULTS+=("SKIP  $1 ($2)"); }

# macOS writes AppleDouble "._name" sidecar files on exFAT/SMB volumes. The Dart test
# loader and gen-l10n try to read them as UTF-8 and crash. Remove only ._ files that are
# gitignored AND sit next to a real file of the same name. GitHub runners never have them.
clean_appledouble() {
  [[ "$(uname -s)" == "Darwin" ]] || return 0
  local n=0 f base
  while IFS= read -r -d '' f; do
    base="$(dirname "$f")/$(basename "$f" | sed 's/^\._//')"
    if [[ -e "$base" ]] && git check-ignore -q "$f" 2>/dev/null; then
      rm -f "$f" && n=$((n + 1))
    fi
  done < <(find . -path ./.git -prune -o -name '._*' -type f -print0 2>/dev/null)
  [[ $n -gt 0 ]] && echo "Removed $n AppleDouble (._*) files (exFAT/SMB metadata)."
  return 0
}

test_files() { find "$1" -name '*_test.dart' ! -name '._*' -type f 2>/dev/null | sort; }

backend_env() {
  # Export DB/JWT vars from backend/.env when they are not already set (no sourcing).
  [[ -f backend/.env ]] || return 0
  local key line
  for key in DB_HOST DB_PORT DB_NAME DB_USER DB_PASSWORD JWT_SECRET; do
    if [[ -z "${!key:-}" ]]; then
      line="$(grep -E "^${key}=" backend/.env | tail -n 1 || true)"
      [[ -n "$line" ]] && export "$key=${line#*=}"
    fi
  done
}

backend_smoke() {
  backend_env
  if [[ -z "${JWT_SECRET:-}" ]]; then
    echo "JWT_SECRET is not set (shell or backend/.env); using a throwaway random one for the smoke test."
    JWT_SECRET="$(openssl rand -base64 64 | tr -d '\n')"; export JWT_SECRET
  fi
  # Resolve the pinned dart binary and call it directly: running through the fvm wrapper
  # would leave the real server as an orphaned child, and fvm outside the repo ignores .fvmrc.
  local dart_bin froot
  dart_bin="$(command -v dart || true)"
  if command -v fvm >/dev/null 2>&1 && [[ -f .fvmrc ]]; then
    froot="$("${FLUTTER[@]}" --version --machine 2>/dev/null | sed -n 's/.*"flutterRoot": *"\([^"]*\)".*/\1/p' | head -n 1)"
    if [[ -n "$froot" && -x "$froot/bin/cache/dart-sdk/bin/dart" ]]; then
      dart_bin="$froot/bin/cache/dart-sdk/bin/dart"
    fi
  fi
  [[ -n "$dart_bin" ]] || { echo "dart not found"; return 1; }
  # tool/build.sh (Pair A) = dart_frog build without shipping backend/.env; plain build on older trees.
  if [[ -x backend/tool/build.sh ]]; then
    (cd backend && ./tool/build.sh) || return 1
  else
    (cd backend && dart_frog build) || return 1
  fi
  # Run the built server from a temp copy on the system disk: on exFAT/SMB volumes the
  # Dart frontend was observed to take >8 minutes to load the program (APFS: ~8 s).
  local work log pid ok=1 path code
  work="$(mktemp -d -t fitmotiv-smoke.XXXXXX)"
  rsync -a --exclude '._*' backend/build/ "$work/" || return 1
  (cd "$work" && "$dart_bin" pub get) || { rm -rf "$work"; return 1; }
  log="$work/server.log"
  # HOST= (empty = unset): some shells export HOST=<machine name>, which the server rejects (IP/localhost only).
  (cd "$work" && HOST= PORT="$SMOKE_PORT" exec "$dart_bin" bin/server.dart) >"$log" 2>&1 &
  pid=$!
  for _ in $(seq 1 120); do
    if curl -fsS "http://127.0.0.1:${SMOKE_PORT}/api/v1/health" >/dev/null 2>&1; then ok=0; break; fi
    kill -0 "$pid" 2>/dev/null || break
    sleep 1
  done
  if [[ $ok -eq 0 ]]; then
    curl -sS "http://127.0.0.1:${SMOKE_PORT}/api/v1/health"; echo
    # /health only runs SELECT 1; seeded endpoints prove migrations + seeds applied.
    for path in /api/v1/quotes/random /api/v1/workouts; do
      code="$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:${SMOKE_PORT}${path}")"
      echo "GET $path -> $code"
      [[ "$code" == "200" ]] || ok=1
    done
    # Same check as CI: at least one migration recorded (needs psql; skipped with a note otherwise).
    if command -v psql >/dev/null 2>&1; then
      local applied
      applied="$(PGPASSWORD="${DB_PASSWORD:-fitmotiv_dev_password}" psql -h "${DB_HOST:-localhost}" -p "${DB_PORT:-5432}" \
        -U "${DB_USER:-fitmotiv_user}" -d "${DB_NAME:-fitmotiv}" -Atc 'SELECT count(*) FROM _migrations' 2>/dev/null || echo 0)"
      echo "_migrations rows: ${applied:-0}"
      [[ "${applied:-0}" -gt 0 ]] || ok=1
    else
      echo "note: psql not found; skipped the _migrations count check"
    fi
  fi
  kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null
  if [[ $ok -ne 0 ]]; then echo "smoke test failed; server log:"; cat "$log"; fi
  rm -rf "$work"
  return $ok
}

clean_appledouble

if [[ "$TARGET" == all || "$TARGET" == backend ]]; then
  backend_env
  step "backend: pub get"      bash -c "cd backend && ${DART[*]} pub get"
  # Only source files git knows about (tracked or not ignored): skips generated build/ and .dart_frog/.
  step "backend: format"       bash -c "cd backend && git ls-files -z --cached --others --exclude-standard -- '*.dart' | xargs -0 ${DART[*]} format --output=none --set-exit-if-changed"
  step "backend: analyze"      bash -c "cd backend && ${DART[*]} analyze"
  files="$(cd backend && test_files test | tr '\n' ' ')"
  if [[ -n "$files" ]]; then
    step "backend: test"       bash -c "cd backend && ${DART[*]} test $files"
  else
    skip "backend: test" "no *_test.dart files"
  fi
  if [[ $SMOKE -eq 1 ]]; then
    if command -v dart_frog >/dev/null 2>&1; then
      step "backend: build + health smoke (port $SMOKE_PORT)" backend_smoke
    else
      skip "backend: smoke" "dart_frog CLI missing: dart pub global activate dart_frog_cli 1.2.14"
    fi
  fi
fi

if [[ "$TARGET" == all || "$TARGET" == flutter ]]; then
  step "flutter: pub get"      "${FLUTTER[@]}" pub get
  clean_appledouble
  step "flutter: format"       "${DART[@]}" format --output=none --set-exit-if-changed lib test
  # Scoped to the client (root also contains backend/); infos are not fatal, warnings/errors are.
  step "flutter: analyze"      "${FLUTTER[@]}" analyze --no-fatal-infos lib test
  files="$(test_files test | tr '\n' ' ')"
  if [[ -n "$files" ]]; then
    # shellcheck disable=SC2086
    step "flutter: test"       "${FLUTTER[@]}" test $files
  else
    skip "flutter: test" "no *_test.dart files"
  fi
  if [[ $ANDROID -eq 1 ]]; then
    step "flutter: build apk (debug, default-flavor dev)" "${FLUTTER[@]}" build apk --debug
  fi
  if [[ $IOS -eq 1 ]]; then
    if [[ "$(uname -s)" == "Darwin" ]]; then
      step "flutter: build ios simulator" "${FLUTTER[@]}" build ios --simulator --debug --no-codesign
    else
      skip "flutter: build ios" "requires macOS"
    fi
  fi
fi

echo ""
echo "================ ci_local summary ================"
printf '%s\n' "${RESULTS[@]}"
echo "=================================================="
exit $FAILED
