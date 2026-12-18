# Decision log

## 2026-12-18: One business database

The supplementary specification overrides the original direct-Supabase data
architecture. PostgreSQL behind FastAPI is the sole business-data authority;
Supabase is primarily used for authentication. This avoids divergent stock
and order sources of truth.

## 2026-12-18: Alembic migration authority

Use Alembic as the ordered migration history. A generated complete SQL
installation artifact must be verified against that history, not edited as a
second independently maintained schema.

## 2026-12-18: Prototype is not an operational backend

The inspected prototype explicitly simulates scanner, checkout and login.
Its visual structure is a reference only; never treat its financial figures,
products, identities or successful demo actions as production truth.

## 2026-12-18: Preserve cost per receipt batch

The user selected separate receipt batches when the same product, manufacturer
lot, and expiry date are received again. Each receipt must retain its exact
unit cost and its own idempotency/audit record; do not merge costs with a
weighted average. Migration `20261218_03` removes the lot uniqueness constraint.
Downgrading to `20261218_02` can restore that constraint only when repeated
product/lot/expiry combinations are absent; never merge or discard their costs.

## 2026-12-18: Per-location stock thresholds

Stock-alert reconciliation uses an optional pharmacy/product/location threshold
and falls back to the product-level minimum when no override exists. It derives
alerts from available database balances, including expiry at the batch/location
level; staff can trigger reconciliation manually, but no scheduler or
notification delivery is configured.

## 2026-12-18: Atomic stock-transfer confirmation

Transfers commit source and destination balances, allocation details and both
ledger legs in one transaction. Confirmation is immediate (`received`); no
partially posted in-transit state is exposed. Batch balances are keyed by
location and optional storage position so a batch can be split across shelves.
Migration `20261218_05` refuses downgrade after transfer history exists or a
batch has multiple position balances rather than silently discarding audit or
stock detail.
