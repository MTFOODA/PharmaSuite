# Agent handover

## Current checkpoint

- Current phase: PH05 pharmacy operations.
- Last completed backend task: PH05-T001 supplier and purchase APIs.
- Current active work: PH01-T005 Flutter foundation and the PH05-T001 supplier
  UI slice; the Flutter changes below are uncommitted and not live-API tested.
- Latest pushed checkpoint: `d6780b09cdebcdddb4b7670f8e964d98d661b87d`
  (`d6780b0`); the current worktree is dirty.
- Current branch: `main`. Catalog (`216e6f5`), catalog docs (`dfa2f78`),
  inventory (`3fe479c`), inventory docs (`844ad0f`), and shelf/alert APIs
  (`9dc922d`) and stock transfers (`34b3e52`) are pushed.
- Alembic head: `20261218_06`; migration upgrade/downgrade/re-upgrade and the
  generated SQL artifact were verified on disposable PostgreSQL 17.

## Completed catalog API

`backend/app/authorization.py` performs transaction-scoped active membership
and role authorization, locking membership rows while each operation runs.
`backend/app/catalog.py` is registered by `backend/app/main.py`; it implements
category listing/creation, pharmacy product search/create/update/publish/
unpublish, barcode attachment and lookup, and verified-only local global
catalog search. Only owners and pharmacists can access these routes. Custom
products start as unverified drafts, and medicine publishing is rejected
until an authorized verification workflow exists. No external provider or
Flutter catalog UI is implemented.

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
location rows, and returns batches in FEFO order. Transfers and alerts are
implemented in separate modules. Stock decrements, adjustments, reservations,
and Flutter inventory screens remain absent.

Migration upgrade/downgrade/re-upgrade passed on a new disposable PostgreSQL
database. The full backend suite passed **97 tests and 1 intentional
SQLite-only concurrency skip**; compilation passed; Pylance had no diagnostics
on the inventory API or tests. Inventory API test rows are fictional and remain in the disposable database
because the movement ledger is append-only. The test database was dropped
after the full-suite run; discard each database after the run.

## Active task next action

The local fictional-session backend is verified and pushed as `d6780b0`.
Uncommitted Flutter work adds `flutter_bloc`, `go_router`, `get_it`, and `dio`;
GetIt setup; a localized GoRouter root with development sessions exposed only
in debug mode; supplier CRUD-create/list, purchase history, and a multi-line
purchase receiving form. The API repository loads suppliers/products/active
locations, posts exact decimal strings with an idempotency UUID, and refreshes
history after successful posting. Added authorized
`GET /v1/pharmacies/{pharmacy_id}/inventory/locations`, with no schema change.

Verification: localization generation and Dart formatting ran;
`flutter analyze` reported no issues; all four
`flutter test --reporter expanded` widget tests passed. They use fake
repositories, including the owner purchase-post workflow and cashier
action-hiding checks; no Flutter request was sent to a running API. The
backend's full `test_inventory_api.py` suite passed **19 tests** on a fresh
PostgreSQL 17 database migrated through `20261218_06`; this covers actual
location endpoint role/tenant isolation and existing inventory/transfer/
purchase behavior. The temporary test database/container was removed. The UI
and backend were tested separately; do not describe them as end-to-end
verified.

Next continue with the Figma-aligned catalog/inventory/shelves/transfers screens
and then other business workflows. Add live client/API integration tests when
the local app environment can provision fictional products and locations.
Keep PH01-T005 and PH05-T001 `IN_PROGRESS` until the applicable client/server
workflow passes. Use the configured API URL for local testing; Android
emulator networking requires an emulator-reachable host. Preserve server-side
membership checks and the production-disabled development-session gate. Do not
enable unverified medicine ordering or payments.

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
