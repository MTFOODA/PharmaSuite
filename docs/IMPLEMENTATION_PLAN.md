# Implementation plan

The status table in [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) is the
single source for task status, dependencies, results and remaining issues.
The full specifications contain detailed per-feature acceptance criteria.

1. **PH01 foundation:** inspect environment and approved design; preserve
   requirements and continuity documents; initialize Flutter; add localization,
   routing, dependency injection, design tokens, accessibility and tests.
2. **PH02 infrastructure:** configure isolated Docker PostgreSQL and backend;
   add FastAPI, SQLAlchemy, Alembic and a reproducible migration process.
3. **PH03 identity:** validate Supabase tokens, tenant membership and roles.
   The project owner has deferred unfinished login/registration/Google OAuth
   flows until the core application works; preserve current security. Add only
   isolated development sessions, disabled outside local development.
4. **PH04 catalog and inventory:** normalized catalog, batches, balances,
   movements, FEFO, concurrent reservations, transfers, alerts and shelves.
5. **PH05 pharmacy operations:** suppliers and purchases, POS, returns,
   dashboard, reports, staff and immutable audit history.
6. **PH06 shopping and orders:** published catalog, favorites, cart,
   addresses, server-validated delivery, orders and prescription review.
7. **PH07 integrations:** authorized payment providers, verified webhooks,
   manual InstaPay verification, notifications, scanner and realtime.
8. **PH08 delivery:** CI for each target, security/integration tests,
   migrations, deployment preparation and final cross-platform verification.

Dependencies include working identity and tenant authorization before private
business features, and transactional inventory before sales and checkout.
Production launch additionally requires clinical/legal review, configured
providers, secure infrastructure, and explicit deployment approval.

## PH04 delivery breakdown

- PH04-T001: tenant-scoped schema for categories, global and pharmacy product
  records, barcodes, stock locations/positions, batches, balances, immutable
  movements, alerts and transfer records. Completed in migration
  `20261218_02`; API behavior is tracked separately.
- PH04-T001B: authorized category/custom-product APIs, search and barcode
  lookup; keep drafts isolated and prevent publishing unverified medicines.
  Implemented and tested in PH04-T001B; see the status table for validation.
- PH04-T001C: external catalog provider; blocked until licensed source
  documentation, access terms and any required credentials are supplied.
- PH04-T002: transactional inventory receiving, exact historical costs,
  idempotent movements, FEFO availability and concurrency controls. API
  vertical slice implemented and PostgreSQL-tested; full inventory UI,
  adjustments, reservations and movement workflows remain.
- PH04-T003: per-location thresholds, storage-position listing/creation, and
  transactional low/out/expiry alert reconciliation; implemented and tested.
- PH04-T004: transactional location and same-location shelf transfers with
  explicit batch or FEFO allocation, idempotency and paired movement history;
  implemented and tested. Transfer UI, cancellation and offline behavior
  remain out of scope until separately implemented.
- PH04-T005: build Figma-aligned Flutter catalog/inventory/shelf/alert/transfer
  screens and connect them to the verified APIs.

## PH05 delivery breakdown

- PH05-T001: supplier directory and transactional purchase receiving. Active;
  include duplicate-invoice protection, exact costs, receiving batches,
  position balances and movement audit. Do not claim discounts/tax or invoice
  attachments work until implemented and tested.
- PH05-T002: POS sales, receipts, returns and safe stock/refund transitions.
- PH05-T003: reports, staff administration, pharmacy settings and audit views.

The database schema alone is not a product feature. Do not expose a workflow
until its backend authorization, transaction semantics, API tests, and client
behavior have been implemented and verified.
