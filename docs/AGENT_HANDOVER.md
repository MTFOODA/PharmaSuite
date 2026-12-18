# Agent handover

## Current checkpoint

- Current phase: PH05 pharmacy operations.
- Last completed task: PH04-T004 stock transfers.
- Current active task: PH01-T005 Flutter application foundation.
- Latest verified checkpoint: `bf103011324ca61936e0baa8dcc170011a479f98`
  pushed to `origin/main`; worktree was clean after verification.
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

PH04-T004 is implemented, verified, and pushed as `34b3e52`. Migration
`20261218_05` enables
NULL-safe position-level balances and detailed transfer lines;
`backend/app/transfers.py` confirms the full transfer transactionally, supports
explicit batch or FEFO allocation, preserves reserved stock, and writes paired
append-only ledger movements. Deterministic sorted endpoint locks prevent
cross-location deadlocks. The final fresh PostgreSQL suite passed 103 tests
with one intentional SQLite-only concurrency skip; `compileall`, generated SQL
comparison, migration downgrade/re-upgrade, historical-row backfill, downgrade
guard, and Pylance checks passed. PH05-T001 now has a backend vertical slice:
migration `20261218_06`, pharmacy-scoped supplier directory/category management,
and purchase history/posting APIs. A fresh PostgreSQL 17 run passed 109 tests
with one intentional SQLite-only concurrency skip. Pylance reported no
diagnostics for the changed Python files; SQL artifact comparison and
`compileall` passed. Empty-database upgrade/downgrade/re-upgrade and the
purchase-history downgrade guard were verified. This is not end-to-end
complete: Flutter UI/integration, discounts/taxes, invoice attachments,
payment settlement and reports remain outstanding. Next implement isolated
fictional local development sessions, then Flutter foundation and feature UI.
Do not enable unverified medicine ordering or payments.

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
