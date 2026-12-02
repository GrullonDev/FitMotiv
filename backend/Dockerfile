# FitMotiv backend image (Dart Frog), used by Render.
#
# Build context: backend/ (Render "Root Directory" = backend).
#   podman build -t fitmotiv-backend backend
#   podman run --rm -p 8080:8080 -e JWT_SECRET=... -e DATABASE_URL_UNPOOLED=... fitmotiv-backend
#
# Configuration comes only from the runtime environment: .env files are kept
# out of the build context (.dockerignore) and tool/build.sh strips the copy
# that `dart_frog build` would make. Keep the versions in sync with
# .github/workflows/ci.yml (DART_VERSION, DART_FROG_CLI_VERSION).
ARG DART_VERSION=3.14.0

FROM docker.io/library/dart:${DART_VERSION} AS build
ARG DART_FROG_CLI_VERSION=1.2.14
ENV PATH="/root/.pub-cache/bin:${PATH}"
RUN dart pub global activate dart_frog_cli "${DART_FROG_CLI_VERSION}"

WORKDIR /app
COPY pubspec.* ./
RUN dart pub get --enforce-lockfile
COPY . .
# Fail the build if a secret file slipped into the context.
RUN if find . -name '.env' -o -name '.env.*' -o -name '*.env' | grep -v '\.env\.example$' | grep -q .; then \
      echo 'Refusing to build: .env file in the build context' >&2; exit 1; fi
RUN sh tool/build.sh \
 && test ! -e build/.env \
 && cd build \
 && dart pub get --offline \
 && dart compile exe bin/server.dart -o bin/server

# Minimal runtime: the AOT binary plus the Dart runtime files (glibc, CA
# certificates used for verify-full TLS to PostgreSQL).
FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /app/build/bin/server /app/bin/server

# Render injects PORT (10000 by default); 8080 is the local default.
ENV HOST=0.0.0.0 \
    PORT=8080
EXPOSE 8080
USER 65532:65532
CMD ["/app/bin/server"]
