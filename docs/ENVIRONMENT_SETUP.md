# Environment setup

## Inspected host

Windows with Flutter 3.47.7 / Dart 3.13.5, Python 3.11, Docker client and
server 29.9.2, and Git are available. `flutter doctor -v` reported missing
Android SDK command-line tools and unknown license acceptance, missing Visual
Studio Desktop development with C++ components, and no detected Chrome.
Edge is available. iOS builds require a macOS host.

Install the missing SDK components through the official Android/Visual Studio
installers, then run `flutter doctor -v`; accept Android licenses interactively
only after reviewing them. The initial web and Android debug builds succeeded
despite the Android doctor warning. A Windows build could not find a suitable
Visual Studio toolchain.

The generated Android/iOS identifiers use `com.example` and must be replaced
with owner-controlled identifiers before OAuth or release. Android release
signing is deliberately not configured; do not distribute unsigned or
debug-signed packages as production releases.

## Planned configuration

The Flutter app will require an environment-specific public Supabase URL and
public client key plus HTTPS API base URL. The backend will require a private
PostgreSQL connection and trusted Supabase issuer/audience/key configuration.
OAuth and provider credentials belong in secure server or platform
configuration, never in source control. Example variable files will be added
with their implementations and must contain no real secrets.

## Hosted Supabase PostgreSQL (verified TLS; schema not migrated)

The target is the existing Supabase project, with one authoritative business
database accessed only by FastAPI and Alembic. Obtain the database connection
URI from the project's **Connect** dialog and configure it privately as
`GREENCARE_DATABASE_URL` in the backend process/secret manager; do not paste it
into Git, Flutter, chat, logs, or shell history. The project URL and public
client key are not PostgreSQL credentials. The connection URI needs the correct
host, port, database name, user and database password; percent-encode reserved
characters in the password. Do not reset the password without authorization.

For a persistent API, select a direct connection if the network supports its
address family, or the shared **session** pooler for IPv4. Copy the actual
pooler host and user from the dashboard rather than guessing them. Set
`PGSSLROOTCERT` to a trusted CA file appropriate for that endpoint (or provide
`sslrootcert` in the URI). The backend forces `sslmode=verify-full`, verifying
both the certificate chain and hostname; weaker modes and connection-parameter
overrides are rejected. Only `sslmode`, `sslrootcert`, and `application_name`
URI query parameters are supported. Transaction-pooler port 6543 is rejected:
its prepared-statement and session-state limitations have not been verified
against this application. See [Supabase's connection guide](https://supabase.com/docs/guides/database/connecting-to-postgres).

`GREENCARE_DATABASE_URL` takes precedence over `POSTGRES_*` for both FastAPI and
Alembic. Each API process can hold up to five pooled connections, so account
for process count and the provider's connection limits. The existing Compose
file is the separate **local Docker** alternative and does not inject the
hosted URI; run a separately configured backend when using Supabase. Do not
treat both databases as authoritative or seed development accounts into a
shared application database. Keep development sessions disabled in any
publicly accessible environment, and run fictional workspaces only against an
isolated development database.

Read-only inspection on 2026-12-18 established a verified-TLS session-pooler
connection, no existing GreenCare tables or Alembic revision in `public`, and
the presence of Supabase-managed schemas. A loopback FastAPI server returned
200 for both health endpoints; readiness checks connectivity, not schema
readiness. The connection role's default privileges grant broad access to
Supabase API roles. Locally tested revision `20261218_07` therefore revokes
direct access and enables RLS as part of the same PostgreSQL migration
transaction. The hosted database remains unmodified.

Before any hosted migration, confirm a verified restorable backup with the
owner and review the non-destructive plan, including conflict checks and
privileges. Apply Alembic revisions `20261218_01` through `20261218_07` in one
transaction, verify schema and API-role denial afterward, and do not touch
Supabase-managed schemas. Never stamp, reset, downgrade, or blindly apply the
fresh-install SQL to an existing database. Hosted transactional inventory and
the pooler's concurrency behavior remain unverified.

PostgreSQL integration tests commit fictional data and require a separately
provisioned, disposable database whose name begins `greencare_test_`, not
merely a different environment variable pointing at existing application
data. The current test harness does not support isolated schemas as a
substitute. Use a separate test project/database and credentials, confirm its
identity before migrating it, and never run tests against the hosted
application database. Tests reject URL connection-target overrides and the
`PGHOSTADDR`/`PGSERVICE` environment variables, but a name prefix alone does
not prove that a database is disposable.

The owner selected Windows-account-bound encryption for a database archive in a
private directory outside the repository. Windows EFS and restrictive file
permissions protect the archive and checksum; access depends on the account's
EFS keys. Copying an EFS file to an unencrypted destination can remove that
protection. Archive decoding and a metadata comparison passed, but no isolated
restore has been run; provider-managed roles, configuration, Storage objects,
and Vault-key recovery are not verified. Do not copy backup contents into Git,
logs, shared locations, or external systems.

## Local Compose

Copy `.env.example` to `.env` and set a strong, local-only
`POSTGRES_PASSWORD`. `POSTGRES_USER` and `POSTGRES_PASSWORD` are required;
`BACKEND_PORT` defaults to 8000. Never commit `.env` or use production
credentials. `SUPABASE_URL` must be the configured HTTPS project origin for
the identity endpoint; `SUPABASE_JWT_AUDIENCE` defaults to `authenticated`.
The example contains the specified public project URL, not a secret. From the
repository root:

```powershell
docker compose up -d --build
docker compose ps
docker compose run --rm --no-deps api alembic upgrade head
docker compose logs -f
Invoke-RestMethod http://127.0.0.1:8000/health/live
Invoke-RestMethod http://127.0.0.1:8000/health/ready
docker compose down
```

Use the configured port if it differs from 8000. The API listens only on
localhost and PostgreSQL has no published host port. To connect locally with
`psql`, use `docker compose exec db sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"'`.
The named volume persists across ordinary `down` and restarts. Do not use
`down --volumes` on data you need to keep. Changing `.env` after database
initialization does not rotate existing PostgreSQL credentials.

The local Compose file defaults to `APP_ENV=development` and enables fictional
sessions, while publishing the API only on localhost. `POST /v1/dev/sessions`
returns one-hour synthetic customer, owner, pharmacist, cashier, and warehouse
bearer tokens for the seeded demo pharmacy. The signing key is generated in
process memory when `GREENCARE_DEV_SESSION_SECRET` is blank; it is not logged
or persisted. Setting `APP_ENV=production` disables both token verification
and session issuance even if the feature flag is accidentally left enabled.
Never use these local settings or synthetic accounts in a production
deployment.

The local database is `pharmacy_suite_db`. The test database name
`pharmacy_suite_test_db` is not automatically created. PostgreSQL integration
tests require a separate, newly created database whose name begins
`greencare_test_`; set `GREENCARE_TEST_DATABASE_URL` to its
`postgresql+psycopg` URL. API tests commit fictional, uniquely identified test
rows. Inventory tests intentionally retain fictional ledger rows because the
movement table is append-only; discard the entire disposable test database
after the suite. Never point tests at the local development database or an
existing user database. Revisions
`20261218_01` through `20261218_06` create identity, tenancy, catalog,
inventory, supplier, and purchase foundations. Category, custom-product, listing-state, barcode, and local
verified-reference catalog endpoints are implemented, as are transactional
inventory receiving, expiry-safe availability, storage positions, location
thresholds, manual alert reconciliation, atomic stock transfers, suppliers,
and purchase receiving. Stock
adjustments, reservations, transfer UI, and scheduled alert delivery are not.
Never downgrade a database with split position balances or transfer history;
migration `20261218_05` refuses those data-losing downgrades. Never run
destructive migration tests on a real or production database. Seed, backup and
restoration workflows are not implemented yet. The local initialization user
is a PostgreSQL superuser; do not reuse this Compose configuration for
production.

Regenerate `database\database_full_migration.sql` from Alembic after each
migration using `backend\.venv\Scripts\python -m alembic -c backend\alembic.ini
upgrade head --sql` and save its standard output as UTF-8. The backend test
suite compares the artifact with the generated SQL, ignoring trailing
whitespace on individual lines.

For backend unit tests on Windows, run `python -m venv backend\.venv`,
`backend\.venv\Scripts\python -m pip install -e "backend[test]"`, then
`backend\.venv\Scripts\python -m pytest backend\tests -q`. Before running
PostgreSQL integration tests, create and migrate a separate database named
`greencare_test_<unique_suffix>`, set `GREENCARE_TEST_DATABASE_URL` for the
test process, and confirm the URL names only that disposable database.
