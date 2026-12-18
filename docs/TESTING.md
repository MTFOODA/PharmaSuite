# Testing

The inventory location-filter increment reproduced two widget failures before
the fix: an unavailable all-locations selection and a debounced search
reverting the selected location. After the fix, `flutter analyze` reported no
issues, `flutter test --reporter expanded` passed **9 tests**, and targeted
Dart formatting checks passed. `flutter build web` succeeded with the existing
CupertinoIcons font-asset and Wasm dry-run warnings. The widget tests use a
fake repository; no live client/server inventory workflow was verified.

An encrypted PostgreSQL archive was created in a private Windows EFS directory.
`pg_restore` successfully read its table of contents and decoded the complete
archive to a discard sink; a SHA-256 checksum was recorded inside the
encrypted directory. A read-only follow-up comparison matched all 40 source
ordinary tables to archive data entries. These checks do not execute a restore
and do not verify Supabase Vault keys, provider-managed configuration,
database-global roles or Storage objects. A compatible isolated restore
environment is still needed.

On 2026-12-18, a read-only verified-TLS connection to the supplied Supabase
session pooler succeeded. A temporary loopback FastAPI server returned HTTP
200 for liveness and readiness with development sessions disabled. Read-only
inspection found no GreenCare tables or Alembic revision in `public`, and
found broad default grants to the Supabase API roles. No hosted writes or
business-data tests were performed. Repeating the readiness check with a
synthetic untrusted CA produced the expected sanitized HTTP 503.

Revision `20261218_07` was tested against isolated PostgreSQL 17 databases
with fictional `anon` and `authenticated` roles and Supabase-like default
grants. A fresh upgrade and a `20261218_06` to `20261218_07` upgrade
succeeded. Privilege checks across all application tables and actual role
queries confirmed that both API roles are denied; RLS is enabled. Downgrading
the revision marker left those protections intact and re-upgrade succeeded.
The complete suite passed **130 tests, 2 skipped**: the verified-TLS test
requires a TLS-configured disposable test database, and one SQLite variant
of a concurrency test intentionally skips. SQL artifact comparison passed.
This does not prove hosted inventory transactions or full-stack behavior.

The Supabase connection configuration checkpoint was verified using a newly
created, disposable PostgreSQL 17 container with a short-lived synthetic TLS
certificate: the full backend suite passed **128 tests, 1 intentional SQLite
concurrency skip**. The suite included concurrent, idempotent inventory
receipts through the actual configured verified-TLS SQLAlchemy pool; a
hostname mismatch produced a sanitized 503. Alembic `current` connected using
the same URL and reported `20261218_06`; the full SQL artifact comparison
passed. The schema-test fixture was separately run with the application
database settings deliberately pointing to a nonexistent database: all
targeted tests passed using only the explicitly configured test URL. Tests also
reject connection-target overrides in the test URL and libpq environment.
This proves neither connectivity to Supabase nor Supavisor compatibility.

Verified on 2026-12-18: `flutter --version`, `flutter doctor -v`, `docker
version`, `flutter pub get`, `flutter gen-l10n`, `flutter analyze` and three
widget tests. `flutter build web`, `flutter build apk --debug` and `flutter
build apk` succeeded. The release APK is unsigned: `apksigner verify` failed,
so it must not be distributed. `flutter build windows` failed because the
Visual Studio toolchain was unavailable. No iOS or physical-device test has
run. Doctor reported the setup issues documented in `ENVIRONMENT_SETUP.md`.

The isolated backend environment passed `python -m pip check`, 22 pytest
cases and `python -m compileall`. A uniquely named temporary Compose project
passed startup, liveness, readiness, PostgreSQL persistence across restart,
special-character password handling and readiness HTTP 503 after database
shutdown. An isolated migration test verified initial upgrade, role, uniqueness
and foreign-key constraints, inactive membership defaults, downgrade,
re-upgrade and fresh installation from generated SQL. Test containers and
volumes were removed. Authentication tests exercised ES256/RS256 signatures,
invalid claims, unavailable key discovery and fail-closed responses using
generated test keys; an unauthenticated Compose request returned 401. No real
Supabase user token was tested. This is not a full security audit,
business-inventory test or production deployment test.

On 2026-12-18, `backend\.venv\Scripts\python -m pytest backend\tests -q`
passed **45 tests** with `GREENCARE_TEST_DATABASE_URL` pointed at a uniquely
named, newly migrated disposable PostgreSQL 17 container. The same membership
tests also ran on SQLite. They cover signed-subject tenant selection, active
membership, inactive/cross-tenant denial, explicit role restrictions, role
changes and revocation on the next request, and sanitized database failures.
The test database used fictional records and was stopped and removed after
the run. `python -m compileall -q backend\app backend\alembic backend\tests`
also passed. These tests do not establish live Supabase compatibility,
transactional authorization for writes, or production readiness.

The subsequent profile-provisioning checkpoint ran the same command with a
freshly migrated disposable PostgreSQL 17 database: **71 passed, 1 skipped**.
The skip was the deliberately PostgreSQL-only concurrency test's SQLite
variant; the PostgreSQL concurrency case passed. Profile tests covered signed
subject selection, forbidden fields, repeat and concurrent provisioning,
transaction and commit failure, and absence of staff memberships. Python
compilation passed. No live Supabase account or real personal data was used.

The catalog/inventory migration checkpoint was validated on a newly created
disposable PostgreSQL 17 database: migration upgrade, downgrade to
`20261218_01`, and re-upgrade succeeded; six schema constraint/ledger tests
passed. The complete backend suite then passed **77 tests with 1 intentional
SQLite-only concurrency skip**. It covered cross-tenant foreign keys, exact
money, unpublished unverified medicines, barcode uniqueness, nonnegative and
reserved stock, position/location isolation, idempotency, append-only trigger,
and FEFO index presence. `compileall` and generated SQL artifact comparison
passed. The test container was stopped and removed.

The catalog API checkpoint was validated on a separate, newly created
disposable PostgreSQL 17 container and database named `greencare_test_catalog`.
Alembic upgrade to head succeeded. The complete backend suite passed **92 tests
with 1 intentional SQLite-only concurrency skip**; this includes PostgreSQL API
tests for category and product creation, same-tenant restrictions, owner and
pharmacist permissions, forbidden roles, draft/unverified publication rules,
partial-update null validation, exact-price representation, search, barcode
check digits/conflicts/tenant lookup, and verified-only local reference search.
Python compilation passed and Pylance reported no diagnostics for the changed
API and test files. The temporary test database/container was removed after
verification. No live provider, production data, or existing database was used.

The inventory receiving checkpoint added migration `20261218_03` for separate
cost-preserving receipt batches. Upgrade, downgrade to `20261218_02`, and
re-upgrade passed on a new disposable PostgreSQL 17 database before any
duplicate-lot receipts were inserted. The full backend suite passed **97 tests
with 1 intentional SQLite-only concurrency skip** on a disposable migrated
PostgreSQL database, and Python compilation passed. Targeted coverage includes
atomic rollback, duplicate-key replay and mismatch, concurrent retries,
repeated lot/expiry with different exact costs, role and tenant denial,
FEFO ordering, expired and fully reserved exclusion, and migration artifact
synchronization. Inventory tests create randomized fictional rows in that
database because the stock ledger is append-only; discard the dedicated test
database after the run. Downgrade to `20261218_02` is safe only when no repeated
product/lot/expiry receipts exist.

The smart-shelf/alert checkpoint added migration `20261218_04` and was verified
on a newly created disposable PostgreSQL 17 database. Alembic upgraded through
head; the complete suite passed **98 tests with 1 intentional
SQLite-only concurrency skip**. Focused integration coverage includes
concurrent/repeated alert reconciliation, tenant and role denial, location
threshold override/fallback, reserved and expired balances, and stale-alert
resolution. `compileall` and the generated migration SQL artifact comparison
passed. Migration downgrade/re-upgrade had also passed before the full suite.
The disposable database contains only fictional test records and must be
discarded after use.

The transfer checkpoint added migration `20261218_05` and was verified on a
newly migrated disposable PostgreSQL 17 database. The complete backend suite
passed **103 tests with 1 intentional SQLite-only concurrency skip**; Python
`compileall` and the generated SQL artifact test passed. Focused transfer tests
cover FEFO allocation across batches, exact total-stock preservation,
same-location position moves, idempotent replay/mismatch, concurrent attempts
against the available balance, transaction rollback on movement failure,
insufficient/reserved/expired stock, and tenant/role/position denial.
Migration upgrade, downgrade to `20261218_04`, and re-upgrade passed on an
empty disposable database. A pre-existing transfer row was backfilled with
source/destination locations and a line number. Downgrade is intentionally
refused once transfer history or split position balances exist. Discard all
transfer test databases after use.

The supplier/purchase checkpoint added migration `20261218_06`, normalized
supplier category links, tenant-scoped supplier APIs, and idempotent purchase
posting. On a newly migrated disposable PostgreSQL 17 database, the full
backend suite passed **109 tests with 1 intentional SQLite-only concurrency
skip**. Coverage includes supplier role/category isolation, exact monetary
totals, purchase retry and payload mismatch, case-insensitive invoice
deduplication, concurrent same-key retries, concurrent duplicate invoice
posting, batch/position balance and movement writes, low/near-expiry alert
updates, invalid tenant references, expired stock rejection, and rollback when
ledger insertion fails. The generated full SQL artifact matched Alembic output;
Python compilation and Pylance diagnostics passed. Migration upgrade,
downgrade to `20261218_05`, and re-upgrade passed on an empty disposable
database. Downgrade after purchase history was confirmed to fail without
removing the records. The databases contain only synthetic test data and must
be discarded after use.

The local fictional-session checkpoint was verified on a newly migrated
disposable PostgreSQL 17 database. The complete backend suite passed **111
tests with 1 intentional SQLite-only concurrency skip**. Tests verify all five
synthetic roles, idempotent demo identity seeding, active membership
authorization, cashier denial from supplier operations, customer membership
absence, and production rejection of both the session endpoint and issued
tokens. `docker compose config --quiet`, Python `compileall`, and Pylance
diagnostics passed. The local Compose API port is loopback-only; the test
container was removed after verification.

The Flutter supplier/purchase slice ran `flutter gen-l10n`, `flutter analyze`,
`flutter test --reporter expanded`, and `flutter build web`. Analysis reported
no issues, the Web build succeeded with a CupertinoIcons font-asset warning,
and all four widget tests passed. Tests cover debug-session selection, supplier list and
creation, multi-line purchase form submission via fake repositories,
purchase-history rendering, owner versus cashier controls, and Arabic RTL
rendering at 320x480 with no layout exception. These widget tests do not prove a
running FastAPI server or client-server workflow.

The initial Flutter catalog UI and supplier/purchase workflow were verified
after fixing mobile test scrolling and registering the catalog fake in every
app test. `flutter gen-l10n`, `dart format`, and `flutter analyze` succeeded;
`flutter test` passed **5 widget tests**; `flutter build web` succeeded. The
build emitted the CupertinoIcons font-asset warning and a successful Wasm
dry-run recommendation. Coverage includes category and unverified-draft
creation, supplier creation and purchase submission, owner/cashier controls,
and Arabic RTL at 320x480. All client tests use fake repositories. They do not
verify an actual HTTP request or end-to-end client/API/database workflow.

The inventory listing increment added `GET /v1/pharmacies/{pharmacy_id}/inventory/products`
without a schema migration; the Alembic head remains `20261218_06`. On a new
disposable PostgreSQL 17 container migrated through head, the full backend
suite passed **114 tests with 1 intentional SQLite-only concurrency skip**.
The inventory API file passed **21 tests**, including pagination/search inputs,
role and tenant scoping, zero-stock location rows, exact batch cost,
location-threshold override, and expired on-hand versus sellable availability.
The disposable container was stopped and removed.

After adding the inventory UI, `flutter analyze` reported no issues, all **7
widget tests passed**, and `flutter build web` succeeded. Widget tests cover
filtering by location, forwarding product/lot search, Arabic RTL layout, and
warehouse read access without catalog creation controls. The PostgreSQL API
tests also verify barcode lookup filtering. Client widgets use fake
repositories; a live API request from Flutter remains unverified. The Web
build reports the existing CupertinoIcons font-asset warning and Wasm dry-run
recommendation. The Arabic inventory screen was exercised at 320x480; its
banner action is stacked at narrow widths and the test reports no overflow.

The active-location endpoint and inventory/purchase API regression suite ran
against a fresh PostgreSQL 17 database migrated to `20261218_06`:
`backend\.venv\Scripts\python -m pytest backend\tests\test_inventory_api.py -q -rs`
passed **19 tests**. Coverage includes active-location response, warehouse read
access, cashier denial, cross-pharmacy denial, and the existing inventory,
transfer, purchase, alert, and development-session cases. The temporary test
container/database was removed. Python compilation and Pylance diagnostics for
the changed API and test files also passed. This backend run was separate from
the Flutter fake-repository tests.

`.github/workflows/backend.yml` configures the same migrated PostgreSQL-backed
suite on GitHub Actions with fictional service credentials and read-only
repository permissions. Its YAML structure was parsed and checked locally.
[GitHub run 50322746304](https://github.com/MTFOODA/Pharmacy-Suite/actions/runs/50322746304)
succeeded at `17e6e08`: **71 passed, 1 skipped**, including the PostgreSQL
concurrency case. The skip was its SQLite variant. Node 24 action versions were
used after an earlier run warned about Node 20.

For PostgreSQL cases, provision a **separate disposable** database whose name
starts with `greencare_test_`, apply `alembic upgrade head`, and set
`GREENCARE_TEST_DATABASE_URL` to its `postgresql+psycopg` URL in the test
process before running pytest. Membership tests roll back test rows; profile
tests commit fictional rows and delete the specific randomly generated IDs
afterward. Never point tests at an existing user or production database. Without this variable,
the PostgreSQL cases are explicitly skipped and SQLite cases still run.

When implemented, run targeted Flutter formatting, analysis, unit and widget
tests; backend lint and pytest; isolated PostgreSQL migrations/integration tests;
and supported platform builds. Critical tests must cover tenant and role
isolation, token verification, FEFO and expiry, simultaneous purchase of the
last unit, idempotency, refunds, delivery boundaries, webhook signatures,
payment amount mismatch, Arabic RTL and accessible responsive layouts.

Use a separate test database and fictional records only. Run Android/Web builds
when their tools are installed, Windows on a suitable Windows runner and iOS on
macOS. Record exact commands and results; do not infer device or build success.
