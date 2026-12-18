# Supabase data API

## Current availability

Three migrations are applied to the development project. The runtime catalog
calls `greencare.browse_reference_catalog`; live public SDK tests passed for
pagination/search/attribution and denial of private reads/writes. Protected
owner/pharmacist success paths still need a real development Auth identity.

The API schema is `greencare`, listed in `supabase/config.toml`. The Flutter
repository requests this schema explicitly; runtime use requires a real
authenticated Supabase session. Production API schema exposure and database
grants must be verified in an isolated Supabase project before use.

## Read access

RLS restricts pharmacy records to active memberships. Authenticated reads of
global product tables are limited to verified records from authorized
providers; owner/pharmacist global search can also return unverified records.
Pharmacy catalog rows are readable by active pharmacy members; the storefront
policy additionally requires published, verified products and approved
medicine compliance. Anonymous reads are not granted by this migration.

## RPC

RPCs are schema-qualified and require an authenticated user:

| Function | Contract |
| --- | --- |
| `greencare.browse_reference_catalog(p_query, p_barcode, p_product_kind, p_limit, p_offset)` | Public read-only food/cosmetics references from explicitly active open sources; excludes medicines/rejected/restricted records, bounds pages, returns attribution. No pharmacy data or writes. |
| `greencare.create_category(p_pharmacy_id, p_name_en, p_name_ar, p_parent_id, p_slug)` | Owner/pharmacist only; creates a same-pharmacy category. |
| `greencare.create_custom_product(...)` | Owner/pharmacist only; creates an unverified draft and does not create inventory. Accepts bilingual names/descriptions, product kind, category, price and minimum stock. |
| `greencare.search_global_catalog(p_pharmacy_id, p_query, p_barcode, p_product_kind, p_provider_id, p_limit, p_offset)` | Owner/pharmacist only; searches authorized-provider products across bilingual names, brand, manufacturer, active ingredients and GTIN; excludes rejected/restricted products and bounds pages to 100 rows/10,000 offset. |
| `greencare.select_global_product(p_pharmacy_id, p_global_product_id, p_category_id, p_selling_price, p_purchase_cost, p_minimum_stock)` | Owner/pharmacist only; selects a non-rejected/non-restricted item, requires a pharmacy-specific selling price and creates a draft without inventory. Medicine compliance remains pending. |

Direct table insert, update and delete privileges are revoked. Table checks
prevent publishing an unverified product and require compliance approval for
medicine publication. Function execution, RLS behavior and errors have not
yet been exercised on an isolated Supabase project.

## Not implemented

Inventory, batches, FEFO, transfers, alerts, suppliers, purchases, POS, orders,
payments, staff administration, notifications, reports, live catalog provider
connectors, Edge Functions, Storage and Realtime are not yet available through
this Supabase API. Do not treat legacy FastAPI endpoints as part of the target
contract.
