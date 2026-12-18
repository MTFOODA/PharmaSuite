# Agent handover

## Current checkpoint

- The owner requested a secure backup and isolated restore test before
  migration. An account-encrypted Windows EFS PostgreSQL archive was created
  in the owner's private backup directory; its table of contents and full
  offline decoding succeeded and a checksum was recorded. A follow-up
  metadata comparison found data entries for all 40 source ordinary tables.
  No restore has been performed. The source includes Supabase Vault; a
  compatible isolated restore environment is unavailable. EFS recovery
  depends on the Windows account's
  encryption keys. Never put dumps, real records, vault contents, keys or
  credentials in Git, logs, shared temporary locations, or external systems.
- Independent UI checkpoint: inventory location filters can now return to
  all locations, and a pending search uses the latest selected location.
  `flutter analyze`, all 9 widget tests and the web build passed; the build
  retained icon-font and Wasm warnings. Tests use a fake repository and do not
  verify a live client/server workflow.
- The owner requested a Supabase-only redesign; the existing FastAPI backend
  remains in place and no functional parity or migration is claimed.
- The supplied connection file had broad inherited filesystem permissions;
  its ACL was restricted to the current Windows user, system and
  administrators. The file remains ignored by Git.
- 2026-12-18 resumed PH02-T005: the owner provided local connection and CA
  files, now ignored by Git. A local scan of reachable historical blobs found
  no matches for the supplied credential candidates or selected common secret
  patterns. Read-only verified-TLS inspection found an empty `public` schema
  for GreenCare and no Alembic revision, but the current role grants broad
  table privileges by default to Supabase `anon` and `authenticated` roles.
  The RLS/revocation migration is implemented and tested locally; confirm
  recovery readiness before hosted writes. Never run application-data tests on
  the hosted database.
- Owner priority update: use the existing Supabase project's hosted PostgreSQL
  as the current single authoritative business database behind FastAPI; retain
  Docker PostgreSQL as an alternative. Authentication flows remain deferred.
- `GREENCARE_DATABASE_URL` and `PGSSLROOTCERT` were supplied privately to a
  temporary process; verified TLS and loopback FastAPI health checks succeeded.
  They are not persisted in the backend process environment. Locally tested
  revision `20261218_07` enables RLS and revokes direct API-role privileges;
  the SQL artifact is synchronized. Fresh PostgreSQL 17 regression: 130
  passed, 2 intentional skips. Obtain confirmation of a verified restorable
  backup and isolated restore, then apply revisions through `20261218_07`
  atomically and verify
  table security without reading private records. Do not seed or test against
  the hosted application database; use a separate disposable database.
- Development session issuance and tokens are disabled in production, but
  their environment flag cannot prove the server is private. Treat PH02-T004
  as in progress: do not expose development mode publicly or seed a shared
  application database; harden and verify deployment isolation.
- The catalog-source assessment now identifies EDA's human-facing
  registered-product search and other candidates but no authorized provider
  adapter. EDA search has a CAPTCHA; no scraping or bypass is authorized.
- Next: confirm hosted recovery readiness, then perform the reviewed atomic
  migration; continue independent Smart Shelves, Stock Alerts and transfer UI
  work while external dependencies remain blocked.
  Do not mark the application complete without real end-to-end verification.
- Current phase: PH05 pharmacy operations.
- Last completed backend task: PH05-T001 supplier and purchase APIs.
- Current active work: a read-only inventory listing API and Flutter inventory
  screen have been implemented, verified and pushed. Continue with shelves,
  alerts and transfers. PH01-T005,
  PH04-T005 and PH05-T001 remain in progress because live client/API behavior
  is not verified.
- Latest pushed checkpoint before the current work: `cf52c6b` (`feat: configure
  verified hosted PostgreSQL connections`). See `git log` for the latest
  checkpoint.
- Current branch: `main`. Catalog (`216e6f5`), catalog docs (`dfa2f78`),
  inventory (`3fe479c`), inventory docs (`844ad0f`), and shelf/alert APIs
  (`9dc922d`) and stock transfers (`34b3e52`) are pushed.
- Alembic head: `20261218_07`; migration upgrade/downgrade/re-upgrade and the
  generated SQL artifact were verified on disposable PostgreSQL 17. The hosted
  database has not been migrated.

## Completed catalog API

`backend/app/authorization.py` performs transaction-scoped active membership
and role authorization, locking membership rows while each operation runs.
`backend/app/catalog.py` is registered by `backend/app/main.py`; it implements
category listing/creation, pharmacy product search/create/update/publish/
unpublish, barcode attachment and lookup, and verified-only local global
catalog search. Only owners and pharmacists can access these routes. Custom
products start as unverified drafts, and medicine publishing is rejected
until an authorized verification workflow exists. The first Flutter catalog
slice now lists categories/products, filters products by text/category, and
creates categories and unverified draft products; it does not edit/archive or
publish products. External provider integration remains blocked.

`backend/tests/test_catalog_api.py` uses a newly migrated disposable
PostgreSQL database, fictional profiles and pharmacies, and targeted cleanup.
The full backend suite passed **92 tests, 1 intentional SQLite-only concurrency
skip**; `compileall` passed and Pylance reported no diagnostics on the changed
API and test files. EAN-13, EAN-8, UPC-A, UPC-E, Code 128 and GS1 vectors are
covered. No existing database was modified.

Catalog checkpoint files: `backend/app/authorization.py`,
`backend/app/catalog.py`, `backend/app/main.py`,
`backend/tests/test_catalog_api.py`, `README.md`, and API/schema/security/
testing/setup/status/plan/changelog/known-issues/handover documentation.

## Completed inventory API

The user chose distinct receipt batches when product, manufacturer lot, and
expiry repeat so each purchase cost remains exact. Migration `20261218_03`
removes the previous lot uniqueness rule; downgrading to `20261218_02` is safe
only if duplicate product/lot/expiry combinations do not exist.

`backend/app/inventory.py` is registered in `backend/app/main.py`. Receipt
operations authorize owner, pharmacist, or warehouse roles in-transaction,
lock idempotency keys, and atomically write batch, balance, and append-only
movement rows. Exact payload retries replay the original batch; changed
payloads conflict. Expired stock cannot be received into sellable inventory.
Availability computes on-hand less reserved, excludes expired and inactive-
location rows, and returns batches in FEFO order. The new
`GET /inventory/products` endpoint returns paginated product/batch/location
rows for active locations, including zero-stock pairs, location threshold
overrides, exact batch costs, and expired physical stock with zero sellable
availability. It supports authorized owner, pharmacist, and warehouse reads,
search by product name/lot/barcode, and an optional active location filter.
Transfers and alerts are implemented in separate modules. Stock decrements,
adjustments, reservations, and shelf/alert/transfer UI remain absent; the
current inventory screen is read-only.

Earlier migration upgrade/downgrade/re-upgrade and the inventory API tests
passed on disposable PostgreSQL. The current implementation adds no schema
change; Alembic head remains `20261218_06`. The full suite passed **114 tests
with 1 intentional SQLite-only concurrency skip** on fresh PostgreSQL 17. The
inventory API suite passed **21 tests**, including the new listing endpoint's
tenant/role/location filtering, zero-stock rows, threshold override, expiry
semantics, barcode search, and exact cost. Each disposable test database and
container was removed after testing.

## Active task progress and next action

The local fictional-session backend is verified and pushed as `d6780b0`.
The pushed Flutter work in `2b6db49` adds shared responsive management
navigation, catalog listing/category/custom-draft forms, and supplier/purchase
screens. The inventory checkpoint `44396b7` adds `GET /inventory/products`,
`InventoryItemResponse`, PostgreSQL API coverage, and feature-first Flutter
inventory model/repository/Cubit/screen. The inventory screen shows batch and
location data, on-hand/reserved/available counts, cost, expiry and thresholds;
it supports location type/location/search filters, pagination, refresh, and an
authorized link to catalog creation. Owner, pharmacist, and warehouse roles
can read; only owner/pharmacist see the catalog action. Backend authorization
remains authoritative.

Verification on this worktree: `flutter gen-l10n`, `dart format`,
`flutter analyze` (no issues), `flutter test` (**7 passed**) and
`flutter build web` (succeeded; CupertinoIcons font-asset and Wasm dry-run
warnings). The narrow 320x480 Arabic inventory view was checked and its banner
action now stacks responsively without overflow. The full backend suite passed
**114 tests, 1 intentional
SQLite-only concurrency skip** on fresh PostgreSQL 17; the targeted inventory
API suite passed **21 tests**, including tenant/role scoping, zero-stock
location rows, exact batch costs, threshold override, expired availability,
and barcode search. No migration was added; Alembic head remains
`20261218_06`. The disposable database/container was removed. Flutter widgets
use fake repositories; no running Flutter-to-FastAPI request was verified.

Next: continue PH04-T005 with Smart Shelves, Stock Alerts and transfer UI using
their existing APIs. Catalog edit/archive/verification remain outstanding.
Keep PH01-T005,
PH04-T005 and PH05-T001 `IN_PROGRESS` until applicable client/server acceptance
criteria are met. Preserve backend membership checks and the
production-disabled development-session gate. Do not enable unverified
medicine ordering or payments.

The project owner has deferred unfinished login/registration flows and Google
OAuth until core business functionality is implemented. Preserve existing
token verification and server authorization. Fictional development sessions
remain a separately tracked task; they must be explicitly local-development
only, production-disabled, and must not bypass protected API authorization.

PH04-T003 is pushed as `9dc922d`: migration `20261218_04`, position
create/list, per-product/location threshold override with product-level
fallback, and pharmacy-locked reconciliation/listing for low, out-of-stock,
near-expiry, and expired conditions. Fresh PostgreSQL full suite: 98 passed,
one intentional SQLite-only concurrency skip. Migration downgrade/re-upgrade,
`compileall`, and generated SQL artifact checks passed. Scheduled delivery,
notifications, and Flutter shelf/alert screens remain unimplemented. Suppliers,
purchases, POS, customer commerce, orders/delivery, reports, payments and
remaining modules are not implemented. Do not enable unverified medicine
ordering or payments.

## Verification commands and blockers

For backend tests on Windows, use:

```powershell
backend\.venv\Scripts\python -m pytest backend\tests -q -rs
```

PostgreSQL API/schema tests require a **new disposable** PostgreSQL database
whose name begins `greencare_test_`, migrated with
`backend\.venv\Scripts\python -m alembic -c backend\alembic.ini upgrade head`,
and selected via `GREENCARE_TEST_DATABASE_URL`. Never point this variable at
the local development or a production database. Remove only the specifically
created temporary test container/database after verification.

External catalog integration remains blocked on a licensed and documented
Egyptian catalog source, authorized access terms, and any required credentials;
see `docs/CATALOG_PROVIDERS.md`. Google OAuth requires approved Google Cloud
client configuration and Supabase redirect setup. Live Supabase verification
needs owner-provided public configuration and a controlled test account.
Android SDK components and Visual Studio C++ tooling are missing on the
recorded host; iOS build verification requires macOS. The Android release
artifact is unsigned and must not be distributed. No production deployment,
payments, or legal/clinical approval has been completed.
