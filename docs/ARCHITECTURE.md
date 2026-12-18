# Architecture

## Intended deployment

Flutter clients (Android, iOS, Windows, Web) authenticate with Supabase Auth
and send access tokens over HTTPS to FastAPI. FastAPI verifies identity and
authorization, implements all business operations, and uses SQLAlchemy with
one authoritative PostgreSQL business database. Supabase Storage may be used
for securely authorized files; it must not become a second business database.
Backend-controlled realtime events require an authoritative refresh on
reconnect. Cloudflare hosts compiled static Flutter Web assets; a separate
container-capable service hosts FastAPI and privately connects to PostgreSQL.
For the current development stage the intended primary business database is
the existing Supabase project's hosted PostgreSQL. Docker PostgreSQL is an
alternative deployment, not a synchronized second authority. A verified-TLS
connection and loopback API health checks succeeded; the hosted schema has not
been migrated or verified for business transactions.

## Repository

`frontend/greencare` is the Flutter project; `backend` will contain FastAPI,
Alembic and tests; `database` will contain documented seeds and a
migration-consistent fresh-install artifact; `docs` holds project continuity.
The Flutter scaffold, FastAPI health and asymmetric-token identity checks,
self-profile provisioning, read-only active pharmacy membership authorization,
local Compose PostgreSQL stack, and identity plus tenant-scoped catalog and
inventory foundations and catalog, inventory, supplier, purchase, shelf,
alert and transfer APIs exist. Authentication sign-in, other feature APIs and
the remaining business schema remain incomplete.

## Boundaries

Flutter features use presentation, domain and data layers as needed; UI
depends on domain abstractions, not database clients. Use BLoC/Cubit, GoRouter,
GetIt, localized resources and typed failures. Backend APIs validate requests,
derive identity from verified tokens, authorize the requested tenant and
delegate atomic business operations to services/repositories. Use exact money,
row locks and idempotency for inventory and financial workflows. No client
may directly mutate business tables or decide payment success.

Alembic is the migration authority. A complete generated SQL installation
artifact must be kept synchronized and checked against the migration history.
Implementation details and tables are proposed until migrations actually exist.

The backend and Alembic share `GREENCARE_DATABASE_URL` when supplied. It uses
Psycopg with `sslmode=verify-full` and a bounded SQLAlchemy pool (five
connections per process, no overflow). Direct connections and the Supabase
session pooler are the intended modes; transaction pooler port 6543 is
rejected pending compatibility verification. The legacy `POSTGRES_*` settings
remain for the local Compose alternative. See `ENVIRONMENT_SETUP.md` for
certificate, isolation and migration precautions.

The current local stack binds the API to loopback and does not publish the
PostgreSQL port. The API process runs as a non-root container user. Its
readiness check verifies a database connection only, not schema readiness.
The Compose database user is the initialization superuser, appropriate only for
isolated development; production needs separate least-privilege roles and a
reviewed secret-management and network configuration.
