#!/bin/sh
# Production build for the FitMotiv backend.
#
# `dart_frog build` copies backend/.env (which holds JWT_SECRET and DB
# credentials) into build/, and the generated build/.dockerignore does not
# exclude it, so `docker build build/` would send the secret into the build
# context and intermediate image layers. This wrapper removes it afterwards.
# Provide configuration as environment variables at runtime instead.
set -eu
cd "$(dirname "$0")/.."

# macOS AppleDouble files (exFAT/network volumes) break route scanning.
find . -name '._*' -not -path './.dart_tool/*' -delete 2>/dev/null || true

dart_frog build

rm -f build/.env
printf '\n# Never ship local secrets (added by tool/build.sh)\n.env\n.env.*\n!.env.example\n' >> build/.dockerignore
echo "build/ ready (build/.env removed; .env excluded from the Docker context)."
