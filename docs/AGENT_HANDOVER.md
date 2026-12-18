# Agent handover

## Current checkpoint

- Current phase: PH04, catalog and inventory.
- Last completed task: PH04-T001B, pharmacy catalog API.
- Next task: PH04-T002, transactional inventory API. It is not started.
- Current branch: `main`. At the start of this checkpoint, HEAD was
  `7b40d9db73fe245c32ee094504e75d22aa8f75dd`. The catalog implementation,
  tests, and documentation updates are validated but must be checkpointed; do
  not assume the remote contains these worktree changes until the commit and
  push are verified.
- Alembic head: `20261218_02`. The schema migration and generated SQL artifact
  were previously verified through upgrade, downgrade to `20261218_01`, and
  re-upgrade on disposable PostgreSQL 17.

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

Files changed for this checkpoint: `backend/app/authorization.py`,
`backend/app/catalog.py`, `backend/app/main.py`,
`backend/tests/test_catalog_api.py`, `README.md`, and the API, schema, security,
testing, setup, status, plan, changelog, known-issues and handover documents.
Recheck `git status --short --branch` and the commit log before continuing.

## Next recommended action

Implement PH04-T002 inventory receiving and FEFO availability as a vertical
slice: validate tenant/role inside the same transaction, store exact historical
unit cost, create batch/location balance and append-only movement records
atomically, require idempotency, and test retry, rollback, expiry, reserved
stock, tenant denial, and concurrent access in disposable PostgreSQL. Do not
implement stock decrement/reservations without the concurrency tests. Update
the Flutter feature only after the backend contract and transaction behavior
pass.

Then continue PH04 smart shelves, alert generation, and transfers. Suppliers,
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
