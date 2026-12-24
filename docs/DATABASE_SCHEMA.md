# Database schema

## Current applied checkpoint

All three current migrations are applied on the existing development project:
`202612180001`, `20261218205105`, `20261218205342`. All 11 tables have RLS.
The latter migrations add source-scoped public read access to non-medicine
open references through `browse_reference_catalog`; pharmacy tables/mutations
remain protected. Hosted SQL fixture tests pass and roll back completely.
Authorized owner/pharmacist success paths still need a genuine Auth identity.
The older unexecuted-migration statements below are historical.

## Migration source and safety

`supabase/migrations/202612180001_catalog_foundation.sql` is the only current
migration. It creates new `greencare` and `greencare_private` schemas and does
not alter `public`, Auth, Storage, Vault, roles or unrelated records. It has
not been executed against any database. `database/database_full_migration.sql`
is generated from the ordered Supabase migrations by
`scripts/sync_database_migration.ps1`.

| Table | Current purpose and constraints |
| --- | --- |
| `profiles` | Optional profile tied to `auth.users`; user can read only their own row. |
| `pharmacies` | Tenant root. |
| `pharmacy_memberships` | Active tenant roles (`owner`, `pharmacist`, `cashier`, `warehouse`); no client writes. |
| `catalog_providers` | Provider authorization/integration state and terms review provenance. No providers are seeded. |
| `global_products`, `global_product_barcodes`, `global_product_ingredients`, `global_product_variants` | Provider-linked names, category, origin, image licensing, ingredients, variants, GTINs and verification/Egyptian-market evidence. Authenticated users can read verified records from authorized providers; owner/pharmacist catalog search can also retrieve unverified records. |
| `categories` | Bilingual recursive pharmacy categories; composite foreign keys prevent cross-pharmacy parent/category links. |
| `products` | Pharmacy-specific listing, exact decimal price/cost, market evidence and source provenance. Global selection requires explicit selling price and creates a draft; it does not create inventory or overwrite pharmacy-specific values. |
| `product_barcodes` | Pharmacy product barcode; unique GTIN and tenant-composite foreign key. |

Product types cover medicines, vitamins, skincare, haircare, oral care,
personal hygiene, baby care, sweeteners, first aid, devices, orthopedic
supports, dressings and custom products. New products default to draft and
unverified. A database check prohibits publishing an unverified product and
requires medicine compliance approval. Category/custom-product creation and
global-product selection are owner/pharmacist RPCs; global search is scoped to
the requested active pharmacy membership and supports bilingual name,
manufacturer, brand, ingredient, GTIN, product-kind and provider filters with
bounded pagination. Direct API-role writes are revoked.

Inventory batches and balances, append-only stock movements, suppliers,
purchases, transfers, orders, financial data, staff invitations and audit
events remain unimplemented in the Supabase schema. Do not infer completion
from the legacy Alembic schema or API.

## Relationships

```text
auth.users -> profiles
auth.users -> pharmacy_memberships -> pharmacies
catalog_providers -> global_products -> global_product_barcodes
                                  -> global_product_ingredients
                                  -> global_product_variants
pharmacies -> categories -> products -> product_barcodes
global_products -> pharmacy products (optional source reference)
```

The first migration has not had a PostgreSQL parser/integration run. It must
be tested, rolled back and reapplied only on an isolated Supabase test branch
or project before any hosted write.
