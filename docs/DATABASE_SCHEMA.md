# Database schema

No schema or migrations have been applied. This is the intended model, not a
claim that the tables exist. The complete entity list and detailed invariants
are in `REQUEST_MASTER.md`, section 31; the supplement makes Alembic
authoritative.

## Principal relationships

```text
Supabase user UUID -> profile -> pharmacy membership -> pharmacy / branch
pharmacy -> listings -> global catalog product -> barcodes / images / variants
pharmacy -> stock locations -> storage positions
listing -> batches -> location balances -> stock movements / reservations
customer -> cart -> order -> order lines / allocations / status history
order or sale -> payments / events / refunds / receipt
supplier -> purchase -> purchase lines -> batches / movements
order -> prescription -> authorized pharmacist reviews
```

Use UUIDs where appropriate, tenant-scoped foreign keys and uniqueness,
nonnegative balance checks, indexed lookup fields, immutable historical
price/cost/address snapshots and exact monetary amounts. Keep expiry and
quarantine separate from sellable stock. The backend must use transactions,
row locks and idempotency for posting purchases, sales, transfers, reservations,
fulfillment and refunds. Never run destructive tests against production.

Database roles and policies must deny direct client business access and
cross-tenant access. Define and test least-privilege database enforcement and
any applicable RLS when the actual database roles and migrations are designed.
