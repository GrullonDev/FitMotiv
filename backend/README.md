# FitMotiv Backend

REST API for the FitMotiv fitness app, built with [Dart Frog](https://dart-frog.dev) and PostgreSQL.

## Prerequisites

- Dart SDK >= 3.8.1
- [Podman](https://podman.io) & `podman compose` (for PostgreSQL). Docker/Docker Compose also works.
- [Dart Frog CLI](https://dart-frog.dev) 1.2.14 (the version CI uses): `dart pub global activate dart_frog_cli 1.2.14`

## Quick Start

```bash
# 1. Start PostgreSQL (use podman compose or docker compose)
podman compose up -d

# 2. Copy and configure environment variables
cp .env.example .env
# Edit .env — JWT_SECRET is REQUIRED (the server refuses to start without a
# secret of at least 32 characters):
#   openssl rand -base64 64

# 3. Install dependencies
dart pub get

# 4. Start the dev server (migrations and seed data run automatically at
#    startup, from the `init` hook in main.dart)
dart_frog dev
```

The server starts at `http://localhost:8080`. If configuration is invalid
(missing/placeholder/short `JWT_SECRET`, bad integers) or the database is
unreachable, startup aborts with a `[FATAL]` message instead of serving
requests.

Production build: `./tool/build.sh && dart build/bin/server.dart`.

> **Secrets:** plain `dart_frog build` copies `backend/.env` (JWT_SECRET, DB
> password) into `build/.env`, and the generated `build/.dockerignore` does not
> exclude it, so `docker build build/` would put it into the build context and
> intermediate layers. `tool/build.sh` runs `dart_frog build`, deletes
> `build/.env` and adds `.env` to `build/.dockerignore`. Never ship
> `build/.env`; provide configuration as environment variables at runtime.
> `.env` is read from the current working directory, so a server started
> inside `build/` (or a container) uses only the process environment.

### Container image (Render)

`backend/Dockerfile` builds the production image with the build context set
to `backend/` (Render: Root Directory `backend`, Dockerfile path
`./Dockerfile`). It installs the pinned Dart SDK and `dart_frog_cli` (same
versions as CI), runs `tool/build.sh`, AOT-compiles the server and ships only
the binary plus the Dart runtime files and CA certificates (`FROM scratch`,
non-root user). `.dockerignore` keeps `.env` files, `build/`, `.dart_tool/`
and tests out of the context, and the build fails if a `.env` file gets in.

The container listens on `HOST=0.0.0.0` and `$PORT` (Render injects it;
default 8080). Configure it only through environment variables: set
`JWT_SECRET` and `DATABASE_URL_UNPOOLED`. The server refuses to start
without `JWT_SECRET`; without a database URL it falls back to the `DB_*`
defaults (localhost) and exits when that connection fails.
Health check: `GET /api/v1/health` (200 with `"database":"connected"`, 503
when the database is unreachable).

```bash
podman build -t fitmotiv-backend backend
podman run --rm -p 8080:8080 \
  -e JWT_SECRET="$(openssl rand -base64 64 | tr -d '\n')" \
  -e DATABASE_URL_UNPOOLED='postgresql://…' fitmotiv-backend
```

> macOS + exFAT/network volumes: Finder creates `._*` AppleDouble files that
> break `dart test` and `dart_frog` route scanning. Remove them with
> `find . -name '._*' -not -path './.dart_tool/*' -delete` before running.

## API conventions

- Success: `{"success": true, "data": ...}`
- Error: `{"success": false, "message": "...", "error": {"message": "..."}}`,
  plus optional `"errors": {"field": ["msg"]}` for validation errors.
  Malformed JSON, invalid UTF-8 or a non-object body returns 400; bodies over
  1 MiB return 413 (checked from `Content-Length` and while streaming).
- List endpoints are paginated with `?limit=` (default 50, clamped to 1..100)
  and `?offset=` (default 0). `data` stays a JSON array and a sibling
  `"pagination": {"limit", "offset", "count", "has_more"}` is added.
  Non-integer values return 400.
- Authenticated routes use `Authorization: Bearer <access_token>`; refresh
  tokens are rejected as bearer tokens.
- Logout revokes refresh tokens only. Access tokens are stateless JWTs and
  stay valid until they expire (`ACCESS_TOKEN_EXPIRY_MINUTES`, default 15);
  clients must discard them on logout.
- Text query parameters (e.g. `category`) containing control characters, or
  longer than 100 characters, return 400.

## API Endpoints

### Health

| Method | Path                 | Auth | Description       |
|--------|----------------------|------|-------------------|
| GET    | `/api/v1/health`     | No   | Health check      |

### Authentication

| Method | Path                    | Auth | Description              |
|--------|-------------------------|------|--------------------------|
| POST   | `/api/v1/auth/register` | No   | Create account           |
| POST   | `/api/v1/auth/login`    | No   | Login (returns tokens)   |
| POST   | `/api/v1/auth/refresh`  | No   | Rotate refresh token     |
| POST   | `/api/v1/auth/logout`   | Yes  | Revoke refresh token (or all if none given) |

### Users

| Method | Path               | Auth | Description          |
|--------|--------------------|------|----------------------|
| GET    | `/api/v1/users/me` | Yes  | Current user profile |
| PATCH  | `/api/v1/users/me` | Yes  | Update profile       |

### Workouts

| Method | Path                        | Auth | Description              |
|--------|-----------------------------|------|--------------------------|
| GET    | `/api/v1/workouts`          | No   | List workouts            |
| GET    | `/api/v1/workouts/random`   | No   | Random workout           |
| GET    | `/api/v1/workouts/:id`      | No   | Workout by ID            |

### Progress

| Method | Path                          | Auth | Description               |
|--------|-------------------------------|------|---------------------------|
| GET    | `/api/v1/progress/weight`     | Yes  | Weight log entries        |
| POST   | `/api/v1/progress/weight`     | Yes  | Log weight                |
| GET    | `/api/v1/progress/goals`      | Yes  | User goals                |
| POST   | `/api/v1/progress/goals`      | Yes  | Create goal               |
| PATCH  | `/api/v1/progress/goals/:id`  | Yes  | Toggle (or set via `is_completed`) |
| GET    | `/api/v1/progress/sessions`   | Yes  | Workout sessions          |
| POST   | `/api/v1/progress/sessions`   | Yes  | Log workout session       |

### Nutrition

| Method | Path                            | Auth | Description          |
|--------|---------------------------------|------|----------------------|
| GET    | `/api/v1/nutrition/meals`       | No   | Meal plans           |
| GET    | `/api/v1/nutrition/recipes`     | No   | List recipes         |
| GET    | `/api/v1/nutrition/recipes/random` | No | Random recipe       |
| GET    | `/api/v1/nutrition/recipes/:id` | No   | Recipe by ID         |
| GET    | `/api/v1/nutrition/water`       | Yes  | Today's water intake |
| PUT    | `/api/v1/nutrition/water`       | Yes  | Update water intake  |

### Quotes

| Method | Path                      | Auth | Description     |
|--------|---------------------------|------|-----------------|
| GET    | `/api/v1/quotes`          | No   | List quotes     |
| GET    | `/api/v1/quotes/random`   | No   | Random quote    |

## Project Structure

```
backend/
├── main.dart                         # Entrypoint: init hook (config + DB + migrations)
├── lib/
│   ├── core/
│   │   ├── config/env.dart           # Environment configuration + validation
│   │   ├── database/database.dart    # PostgreSQL connection pool
│   │   ├── database/migrator.dart    # Database migration runner
│   │   ├── middleware/               # auth, error handler, request logger
│   │   └── utils/                    # JSON envelopes, JWT, hashing, request helpers
│   ├── database/seeds/seed_data.dart # Seed data for development
│   ├── features/*/data/              # Repositories (auth, users, workouts, ...)
│   └── server_init.dart              # One-time server initialization
├── routes/api/v1/                    # File-system based routing
├── test/                             # Unit tests + DB integration tests
├── docker-compose.yml                # PostgreSQL container (works with podman compose)
├── Dockerfile, .dockerignore         # Production image (Render), see "Container image"
├── .env.example                      # Environment template
└── pubspec.yaml
```

## Tests

```bash
dart analyze
dart test                 # unit tests; DB integration tests are skipped
```

DB integration tests (`test/integration/`) run only when `TEST_DB_HOST`,
`TEST_DB_PORT`, `TEST_DB_NAME` and `TEST_DB_USER` are ALL set
(`TEST_DB_PASSWORD` optional); there are no defaults, and a partial
configuration skips the suite. They DROP and recreate the `public` schema, so
use a dedicated, disposable database owned by the connecting role (never your
development database):

```bash
TEST_DB_HOST=127.0.0.1 TEST_DB_PORT=5432 TEST_DB_NAME=fitmotiv_test \
TEST_DB_USER=fitmotiv_user TEST_DB_PASSWORD=fitmotiv_dev_password dart test
```

## Database

Seed data (quotes, 6 public workouts with 5–7 exercises each, meal plans,
recipes) is inserted at startup. Seeding is idempotent: catalog tables are
seeded only when empty, and exercises are added only to stock workouts that
have none (this also back-fills databases created by earlier versions; user
workouts are never touched).

PostgreSQL 16 via Podman (or Docker). Migrations run automatically on server start
and are defined in `lib/core/database/migrator.dart`.

### Tables

- `users` — accounts with hashed passwords
- `refresh_tokens` — rotation-based refresh tokens
- `workouts` — workout catalog
- `exercises` — exercises per workout
- `weight_log` — user weight entries
- `goals` — user fitness goals
- `workout_sessions` — completed workout records
- `meal_plans`, `recipes` — nutrition content
- `water_log` — daily water intake
- `quotes` — motivational quotes

## Environment Variables

See `.env.example` for the full list. Key ones:

| Variable                     | Description                   |
|------------------------------|-------------------------------|
| `DATABASE_URL_UNPOOLED`      | Hosted PostgreSQL URL (direct, unpooled connection). Wins over `DATABASE_URL` and `DB_*` |
| `DATABASE_URL`               | Fallback PostgreSQL URL when `DATABASE_URL_UNPOOLED` is unset |
| `DB_HOST`, `DB_PORT`, etc.   | Local PostgreSQL connection (no TLS), used when no URL is set |
| `JWT_SECRET`                 | **Required.** Secret for signing JWTs (>= 32 chars, not the placeholder) |
| `DB_POOL_SIZE`               | Max pooled DB connections (default: 10) |
| `HOST`, `PORT`               | Optional bind overrides, see below |
| `ACCESS_TOKEN_EXPIRY_MINUTES`| Access token lifetime (default: 15) |
| `REFRESH_TOKEN_EXPIRY_DAYS`  | Refresh token lifetime (default: 30) |
| `MAX_LOGIN_ATTEMPTS`         | Failed logins before lockout  |
| `LOGIN_LOCKOUT_MINUTES`      | Lockout duration              |

### Hosted PostgreSQL (Neon)

Set `DATABASE_URL_UNPOOLED` to the provider's **direct** connection string
(Neon: Connect → disable "Connection pooling"). The server keeps its own pool
and runs migrations at startup, which should not go through a transaction
pooler; `DATABASE_URL` is only a fallback.

- TLS is always `verify-full`: the certificate chain and host name are
  verified against the system CA store. `sslmode=require` (as printed by
  Neon) is upgraded; `channel_binding` and other parameters are ignored (the
  driver has no SCRAM channel binding; verified TLS authenticates the server).
- `sslmode=disable` is accepted only for `localhost` / loopback addresses.
- Logs show the host, database, source variable and TLS mode, never the user
  name or password:
  `[DB] Pool (max 10) connected to PostgreSQL <version> at ep-….neon.tech:5432/neondb (source DATABASE_URL_UNPOOLED, sslmode verify-full)`.
- Startup failures are logged without details, e.g.
  `[FATAL] Server initialization failed: ServerException (SQLSTATE 28P01)`
  (28P01 = wrong password, 3D000 = unknown database) or
  `BadCertificateException (TLS certificate verification failed)`.

### Bind address and port

Resolved in `main.dart` (`run` hook), highest priority first:

| | Address | Port |
|---|---|---|
| 1. process environment | `HOST` | `PORT` |
| 2. `.env` in the working directory | `HOST` | `PORT` |
| 3. dart_frog default | built server: all interfaces (IPv4 + IPv6); `dart_frog dev`: `--hostname` or all interfaces | built server: 8080; `dart_frog dev`: `--port` (default 8080) |

- `HOST` must be an IP literal (`0.0.0.0`, `127.0.0.1`, `::`) or `localhost`
  (= `127.0.0.1`); anything else aborts startup. `HOST=0.0.0.0` is IPv4 only;
  leave it unset for dual-stack.
- A `PORT` in `.env` overrides `dart_frog dev --port`, so `.env.example`
  leaves both commented out.
- The actual binding is logged as `[Server] Listening on <address>:<port>`.

Process environment variables take precedence over values in `.env`; empty
values are treated as unset (defaults apply).
