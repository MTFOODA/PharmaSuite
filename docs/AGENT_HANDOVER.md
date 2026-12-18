# Agent handover

## Current checkpoint

- Current phase: PH04, catalog and inventory.
- Last completed task: PH04-T002 inventory receiving and availability API.
- Current active task: PH04-T004 stock transfers; PH04-T003 has been
  implemented, verified, documented, and is ready to checkpoint.
- Current branch: `main`. Catalog (`216e6f5`), catalog docs (`dfa2f78`),
  inventory (`3fe479c`), and inventory docs (`844ad0f`) are pushed.
- Alembic head: `20261218_04`; migration upgrade/downgrade/re-upgrade and the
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
location rows, and returns batches in FEFO order. Stock decrements, adjustments,
reservations, transfers, alerts, and Flutter inventory screens remain absent.

Migration upgrade/downgrade/re-upgrade passed on a new disposable PostgreSQL
database. The full backend suite passed **97 tests and 1 intentional
SQLite-only concurrency skip**; compilation passed; Pylance had no diagnostics
on the inventory API or tests. Inventory API test rows are fictional and remain in the disposable database
because the movement ledger is append-only. The test database was dropped
after the full-suite run; discard each database after the run.

## Active task next action

Commit and push the verified PH04-T003 changes. The implementation is migration
`20261218_04`, position create/list, per-product/location threshold override
with product-level fallback, and pharmacy-locked reconciliation/listing for
low, out-of-stock, near-expiry, and expired conditions. On a newly migrated
disposable PostgreSQL 17 database, the full suite passed 98 tests with one
intentional SQLite-only skip. `compileall`, migration upgrade/downgrade/
re-upgrade, and generated SQL artifact checks passed. Scheduled delivery,
notifications, and Flutter shelves/alerts remain unimplemented.

Then implement PH04-T004 stock transfers using the existing transfer schema:
lock/authorize and post source/destination batch balances atomically,
idempotently, with append-only movement audit. Do not treat header/item rows as
a completed workflow. Suppliers,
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
