# Database schema

Alembic revision `20261218_01` defines the first three tables below. It was
tested only in disposable databases; it is not automatically applied on
startup. The remaining entities in `REQUEST_MASTER.md`, section 31, are
planned, not implemented. Alembic is authoritative.

| Table | Implemented columns and constraints |
| --- | --- |
| `profiles` | UUID primary key supplied from the verified Supabase subject, optional display name and creation timestamp. The database itself does not verify tokens. |
| `pharmacies` | Generated UUID primary key, required nonblank English name, optional Arabic name and creation timestamp. |
| `pharmacy_memberships` | Composite pharmacy/profile primary key, restrictive foreign keys, checked staff role, creation timestamp and `is_active` defaulting to false. Indexed by profile. |

The five allowed staff roles are owner, pharmacist, cashier,
warehouse employee and delivery employee. Customer profiles do not acquire a
staff membership merely by registration. The API can provision a profile for
the verified token subject and checks active membership for its read-only
pharmacy endpoints; membership
administration, operational permission enforcement and audit logging remain
unimplemented.
The checked-in `database_full_migration.sql` is generated from Alembic and
currently contains only this initial schema.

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
