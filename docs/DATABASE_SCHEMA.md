# Database schema

Alembic revisions `20261218_01` through `20261218_07` define the schema and
access protections below. They were tested in disposable databases and have
not yet been applied to the hosted database; migrations are not automatically
applied on startup. The remaining entities in
`REQUEST_MASTER.md`, section 31, are planned. Alembic is authoritative.

| Table | Implemented columns and constraints |
| --- | --- |
| `profiles` | UUID primary key supplied from the verified Supabase subject, optional display name and creation timestamp. The database itself does not verify tokens. |
| `pharmacies` | Generated UUID primary key, required nonblank English name, optional Arabic name and creation timestamp. |
| `pharmacy_memberships` | Composite pharmacy/profile primary key, restrictive foreign keys, checked staff role, creation timestamp and `is_active` defaulting to false. Indexed by profile. |

Revision `20261218_02` adds tenant-scoped catalog and inventory foundations;
revision `20261218_03` adjusts batch identity to preserve each receipt cost;
revision `20261218_04` adds location-specific minimum-stock overrides; revision
`20261218_05` adds position-level balances and auditable transfer allocations;
revision `20261218_06` adds tenant-scoped supplier and purchase records:

| Table | Purpose and invariants |
| --- | --- |
| `categories` | Pharmacy-owned bilingual hierarchy with per-pharmacy slugs, ordering, visibility, archive timestamp, and same-pharmacy parent/category foreign keys. |
| `global_products` / `global_product_sources` / `global_product_barcodes` | Shared reference metadata, source provenance and unique global barcode mappings; no pharmacy price or stock. External data sources are not integrated until licensed and verified. |
| `pharmacy_products` / `product_barcodes` | Pharmacy-owned product details, exact `NUMERIC(12,2)` selling price, minimum stock and listing state. Composite foreign keys prevent cross-pharmacy categories; medicine listings cannot be published until marked verified. Barcode uniqueness is pharmacy-scoped. |
| `stock_locations` / `storage_positions` | Tenant-owned warehouse/store locations and uniquely coded positions. Composite keys keep positions within their pharmacy and balances in the position's actual location. |
| `inventory_batches` / `inventory_balances` | Lot, optional expiry, received quantity, exact historical unit cost and per-batch/location/position on-hand and reserved quantities. A NULLS-NOT-DISTINCT unique constraint allows split shelf balances while preventing duplicate unassigned balances; checks prohibit negative balances or over-reservation. Revision `20261218_03` preserves costs for repeated receipt lots. Downgrading `20261218_05` is blocked when balances are split across positions. |
| `stock_movements` | Idempotent, actor-attributed, tenant-scoped append-only ledger. A PostgreSQL trigger rejects row updates and deletes. |
| `stock_transfers` / `stock_transfer_items` | Tenant-scoped idempotent transfer headers and batch allocation lines, including source/destination locations and positions, note, actor, and positive quantity. A composite foreign key keeps every line attached to its header's actual endpoints. |
| `stock_alerts` | Tenant/product/location-scoped alert history with an active-condition partial unique index. Reconciliation creates low/out/expiry alerts from live balances, deduplicates active conditions, and resolves conditions that disappear. |
| `product_location_thresholds` | Optional per-product/per-location nonnegative minimum-stock override. Alert calculations fall back to `pharmacy_products.minimum_stock` when no override exists. |
| `suppliers` / `supplier_categories` | Private supplier contact/payment terms and normalized product-category relationships, restricted to the owning pharmacy. Suppliers are archived through `is_active`, not deleted. |
| `purchases` / `purchase_items` | Posted supplier invoices with pharmacy-scoped idempotency and supplier-invoice uniqueness. Each line links its exact unit cost/total to a received batch and the actual location/storage position. Downgrade is refused after purchase history exists. |

The five allowed staff roles are owner, pharmacist, cashier,
warehouse employee and delivery employee. Customer profiles do not acquire a
staff membership merely by registration. The API can provision a profile for
the verified token subject, checks active membership for its pharmacy endpoints,
restricts catalog operations to owners and pharmacists, and supports authorized
receiving, read-only FEFO availability, storage-position listing/creation,
location thresholds, alert reconciliation, atomic location/position transfers,
supplier management, and transactional purchase receiving. Inventory
adjustments, reservations, membership administration, discounts/taxes, invoice
attachments, and scheduled alert delivery remain unimplemented.
`database/database_full_migration.sql` is generated from the complete ordered
Alembic history and checked against its output in tests. Inventory receiving
FEFO availability and transfer APIs exist; seed categories and direct public
database access do not. Revision `20261218_07` enables RLS without public
policies and revokes direct `PUBLIC`, `anon`, and `authenticated` table grants
on all current business tables and `alembic_version`. The table owner still
bypasses RLS; backend authorization is mandatory. A downgrade of the revision
marker intentionally retains these protections. Future business tables must
receive equivalent protections in their own migration transaction. Stock
reservation, adjustment, purchase, sale, and return write workflows must lock
and authorize within their database transaction before they can be used.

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

Direct client business access is denied by the tested migration; cross-tenant
authorization remains the backend's responsibility. A separate
least-privilege backend database role is still required.
