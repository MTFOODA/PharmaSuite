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
