# API documentation

## Implemented health endpoints

| Method and path | Success | Failure |
| --- | --- | --- |
| `GET /health/live` | `200 {"status":"ok"}` when the process responds | No database check is performed. |
| `GET /health/ready` | `200 {"status":"ok"}` after a PostgreSQL `SELECT 1` | `503 {"detail":"Database unavailable or misconfigured"}` without connection details. |

These endpoints are intentionally unauthenticated and expose no business data.
Readiness does not verify migrations or application authorization.
FastAPI's generated OpenAPI is available on the local API at `/docs`.

## Identity

`GET /v1/me` requires a Supabase `Authorization: Bearer <access token>` and
returns `200 {"user_id":"<uuid>"}` only after asymmetric signature, issuer,
audience, expiry, subject and authenticated role verification. Missing or
invalid tokens return 401; missing configuration or key-discovery failures
return 503. It does not create a profile, verify a current session against
Supabase, authorize a pharmacy membership, or expose business data.

## Local fictional development sessions

Only the local Compose development environment enables
`POST /v1/dev/sessions`. It returns short-lived synthetic customer, owner,
pharmacist, cashier, and warehouse employee bearer tokens plus their fixed
fictional user/pharmacy UUIDs. The route seeds fictional profiles and active
staff memberships idempotently; the customer has no staff membership. All
protected operations continue to authorize the token subject against current
database memberships and explicit role allowlists.

The development verifier accepts only HS256 tokens with the dedicated local
issuer, audience, key ID, and `dev: true` claim while both `APP_ENV=development`
and `GREENCARE_DEV_SESSIONS_ENABLED=true`. The API is published only on
`127.0.0.1` by the local Compose file. Outside that exact development
configuration the route returns `404` and development tokens return `401`.
Production deployments must not use local Compose settings or enable this
flag. Supabase ES256/RS256 verification is unchanged.

## Profile provisioning

`GET /v1/me/profile` returns the verified subject's `user_id` and nullable
`display_name`, or `404` if no profile has been provisioned.
`POST /v1/me/profile` accepts a JSON object with an optional `display_name`
(1–200 characters after whitespace trimming, without NUL, or null) and returns `200` with
the same profile shape after the database transaction commits. Unknown fields,
including user IDs and staff roles, are rejected with `422`. Retrying does not
change an existing profile, even if a different name is supplied. No staff
membership is created. Both endpoints require a valid access token and can
return `401` or a sanitized `503` when authentication or the database is
unavailable. This is profile provisioning, not Supabase account registration
or profile editing.

## Pharmacy memberships

Both endpoints require the verified bearer token above and query the business
database for the token subject on every request. No user ID or staff role
supplied by the client grants access.

| Method and path | Success | Failure |
| --- | --- | --- |
| `GET /v1/pharmacies` | `200` with an array of active memberships; a customer with none gets `[]`. | `401` for missing/invalid token; `503` if authentication or the database is unavailable. |
| `GET /v1/pharmacies/{pharmacy_id}` | `200` with the caller's active membership for that pharmacy. | `404` for nonexistent, inactive, or another user's pharmacy; `401`/`503` as above. |

Each membership contains `pharmacy_id`, `name_en`, nullable `name_ar`, and the
caller's `role`. A reusable backend dependency can restrict endpoints to
explicitly permitted staff roles, returning `403` for an active member with an
insufficient role. Membership administration and business operations beyond
the catalog, inventory, transfer, and alert APIs documented below remain
unimplemented.
Mutations keep authorization and changes in a transaction with appropriate
locking and audit controls.

## Pharmacy catalog

All catalog routes below require a verified Supabase bearer token and an active
membership in `{pharmacy_id}` with the `owner` or `pharmacist` role. Membership
authorization and each route's database work occur in the same transaction;
membership rows are locked during the operation. Inactive, nonexistent, and
other tenants' pharmacies return `404`; an active member with a disallowed role
receives `403`.

| Method and path | Behavior |
| --- | --- |
| `GET /v1/pharmacies/{pharmacy_id}/categories` | List non-archived pharmacy categories ordered by display order and English name. |
| `POST /v1/pharmacies/{pharmacy_id}/categories` | Create a bilingual category. Accepts `slug`, `name_en`, optional `name_ar`, descriptions, same-pharmacy `parent_id`, `display_order`, and `is_visible`; returns `201`. |
| `GET /v1/pharmacies/{pharmacy_id}/products` | List and search only this pharmacy's products. Optional `query`, `listing_status`, `category_id`, `limit` (1–100), and `offset` (0–10000). |
| `POST /v1/pharmacies/{pharmacy_id}/products` | Create a custom product as `unverified` and `draft`; accepts bilingual names/descriptions, `product_kind`, exact two-decimal `selling_price`, optional category, and minimum stock; returns `201`. Client-supplied identity, verification, and listing state are rejected. |
| `PATCH /v1/pharmacies/{pharmacy_id}/products/{product_id}` | Update the editable product fields. Verification status, product kind, tenant, and listing state cannot be changed here. Explicit null is rejected for required English name, price, and minimum stock; nullable descriptions/category/Arabic name can be cleared. |
| `POST /v1/pharmacies/{pharmacy_id}/products/{product_id}/publish` | Publish an eligible product. Unverified medicines return `409`; they must be reviewed through an authorized verification workflow, which is not yet implemented. |
| `POST /v1/pharmacies/{pharmacy_id}/products/{product_id}/unpublish` | Stop listing without deleting the product. |
| `POST /v1/pharmacies/{pharmacy_id}/products/{product_id}/barcodes` | Add an `ean8`, `ean13`, `upca`, `upce`, `code128`, or `gs1` barcode after format/check-digit validation; returns `201`, duplicate pharmacy-scoped values return `409`. |
| `GET /v1/pharmacies/{pharmacy_id}/products/by-barcode/{barcode}` | Exact barcode lookup within the authorized pharmacy; unknown or other-tenant values return `404`. |
| `GET /v1/pharmacies/{pharmacy_id}/global-catalog?query=...` | Search only locally stored reference products marked verified. No external provider is called or implied. |

Malformed input returns `422`; database constraint conflicts return a stable
`409` without SQL details. Database connectivity failures use the existing
sanitized `503` response. Category slugs and barcodes are unique within a
pharmacy. A published medicine must be marked verified by an authorized
verification process; the current API intentionally has no endpoint that
grants that state.

The catalog API does not include external provider integration, image uploads,
or customer storefront access. The initial Flutter catalog screen supports
listing, filtering, category creation and unverified draft products. Inventory
and alert APIs below are separate backend features.

## Pharmacy inventory

Inventory API operations require a verified bearer token and active membership
in the path pharmacy. Receiving permits `owner`, `pharmacist`, and
`warehouse_employee`; availability and active-location reads permit the same
roles. Authorization and data changes are in one transaction. No customer-facing
route exposes purchase costs.

| Method and path | Behavior |
| --- | --- |
| `POST /v1/pharmacies/{pharmacy_id}/inventory/receipts` | Atomically create a cost-preserving receipt batch, location balance, and append-only `receipt` movement. |
| `GET /v1/pharmacies/{pharmacy_id}/inventory/products?location_id=...&search=...&limit=100&offset=0` | Return paginated product/batch/location rows, including zero-stock product/location pairs, for the authorized pharmacy. |
| `GET /v1/pharmacies/{pharmacy_id}/inventory/products/{product_id}/availability` | Return positive available batch balances, optionally filtered by `location_id`, sorted FEFO with non-expiring batches last. |
| `GET /v1/pharmacies/{pharmacy_id}/inventory/locations` | List this pharmacy's active stock locations for authorized staff. |

Inventory listing reads permit `owner`, `pharmacist`, and
`warehouse_employee`. Search matches English/Arabic product names, lot numbers
and barcodes. Results are ordered by product, location, and FEFO batch expiry;
`limit` is 1–100 and `offset` is 0–10000. Each row includes the exact selling
price and batch acquisition cost, location and optional shelf position,
on-hand/reserved/available quantities, and the per-location minimum-stock
override (falling back to the product default). Expired stock remains visible
with its physical on-hand quantity, but `available_quantity` is zero. An
explicit inactive or cross-pharmacy `location_id` returns `404`.

Receipt JSON fields: `product_id`, `location_id`, optional `storage_position_id`,
`lot_number`, optional `expires_on`, positive integer `quantity`, exact
two-decimal `unit_cost`, UUID `idempotency_key`, and optional `reference`.
Products, active locations, and optional active positions must belong to the
same pharmacy. Past expiry dates are rejected because no quarantine workflow
exists. Unavailable or cross-tenant references return `404`; invalid input
returns `422`.

The idempotency key is locked transactionally. A retry with the same actor and
identical receipt returns `201` with the original batch and `replayed: true`;
reusing the key for a different payload returns `409`. A repeated product/lot/
expiry can create another receipt batch so its exact acquisition cost remains
separate. Each batch, balance, and ledger movement commits or rolls back as one
unit.

Availability is calculated as `quantity_on_hand - quantity_reserved`, excludes
expired and zero-available balances, and orders finite expiries earliest first.
It is a read operation only; sale reservations, stock decrements, and
adjustments are not implemented.

## Stock transfers

Transfer routes require an active `owner`, `pharmacist`, or
`warehouse_employee` membership. Authorization, balance updates, transfer
records, and append-only movement entries run in the same PostgreSQL
transaction.

| Method and path | Behavior |
| --- | --- |
| `POST /v1/pharmacies/{pharmacy_id}/inventory/transfers` | Confirm a location or storage-position transfer. |
| `GET /v1/pharmacies/{pharmacy_id}/inventory/transfers/{transfer_id}` | Read the authorized pharmacy's transfer and allocated batch/position lines. |

The POST body contains `source_location_id`, `destination_location_id`, a
nonempty `items` array (up to 100 requested lines), a UUID
`idempotency_key`, and an optional `note` (up to 500 characters). Each item
contains `product_id`, positive `quantity`, optional `batch_id`,
`source_storage_position_id`, and `destination_storage_position_id`. Omit
`batch_id` for automatic FEFO allocation. Source stock must be available
(`quantity_on_hand - quantity_reserved`) and unexpired. A same-location shelf
move requires two distinct active positions. Locations and positions must be
active and belong to the authorized pharmacy.

Confirmation moves source and destination balances atomically and immediately
returns status `received`; there is no separately committed in-transit state.
The response lists each batch allocation and both location/position endpoints.
Each allocation writes paired negative/positive `transfer` ledger entries that
reference its transfer line, preserving total stock. Repeating the same key,
actor, and request replays the original response; a changed payload, actor, or
key already used by another stock operation returns `409`. Insufficient,
reserved-only, or expired stock returns `409`; inaccessible products,
locations, batches, or positions return `404`.

Transfer history does not expose purchase costs. Transfer create/detail APIs
are backend-only; no Flutter confirmation, cancellation, draft, or offline
workflow exists.

## Suppliers and purchases

Supplier routes require a verified subject and active membership in the path
pharmacy. Reads permit `owner`, `pharmacist`, and `warehouse_employee`;
supplier creation and updates permit only `owner` and `pharmacist`. Supplier
categories are UUIDs for active categories belonging to the same pharmacy.
Supplier records are deactivated through `is_active`; they are not hard-deleted.

| Method and path | Behavior |
| --- | --- |
| `GET /v1/pharmacies/{pharmacy_id}/suppliers?query=...&is_active=...&limit=50&offset=0` | Search and page the authorized pharmacy's supplier directory. |
| `POST /v1/pharmacies/{pharmacy_id}/suppliers` | Create supplier contact/payment terms and optional product category IDs; returns `201`. |
| `GET /v1/pharmacies/{pharmacy_id}/suppliers/{supplier_id}` | Read one supplier in the authorized pharmacy. |
| `PATCH /v1/pharmacies/{pharmacy_id}/suppliers/{supplier_id}` | Update supplier details, categories or active status; no physical delete. |
| `POST /v1/pharmacies/{pharmacy_id}/purchases` | Post one supplier invoice and receive all lines atomically. |
| `GET /v1/pharmacies/{pharmacy_id}/purchases?supplier_id=...&limit=50&offset=0` | List purchase history with stored lines. |
| `GET /v1/pharmacies/{pharmacy_id}/purchases/{purchase_id}` | Read one purchase and its batch/location details. |

Purchase posting permits `owner`, `pharmacist`, and `warehouse_employee`.
The request includes `supplier_id`, `supplier_invoice_number`, `purchase_date`,
an active `location_id`, `idempotency_key`, and 1–100 item lines. Each line
includes `product_id`, `lot_number`, optional future/current `expires_on`,
positive `quantity`, exact two-decimal `unit_cost`, and optional active
`storage_position_id` at the receiving location. Each purchase creates a
separate batch to preserve acquisition cost, a purchase item, balance, and
append-only `receipt` movement with a purchase reference. A same-actor replay
with the same key and payload returns the original purchase; changed requests
return `409`. Invoice numbers are unique per supplier/pharmacy (case-insensitive
at the API) and duplicate posting returns `409`. Header, lines, batches,
balances, ledger entries, and affected low-stock/near-expiry alerts commit or
roll back together.

Discounts, configured taxes, invoice-file attachments, supplier-payment
settlement, and reporting are not supported by this API yet. Do not treat the
stored subtotal as a tax-inclusive payable amount or claim invoice documents
are stored. The Flutter supplier and purchase flows are in progress and were
widget-tested with fake repositories; a live client/API integration has not
been verified.

## Smart shelves and stock alerts

These staff routes require an active `owner`, `pharmacist`, or
`warehouse_employee` membership in the path pharmacy.

| Method and path | Behavior |
| --- | --- |
| `POST /v1/pharmacies/{pharmacy_id}/storage-positions` | Create a named position in an active tenant location; duplicate location codes return `409`. |
| `GET /v1/pharmacies/{pharmacy_id}/locations/{location_id}/positions` | List active positions for that authorized location. |
| `PUT /v1/pharmacies/{pharmacy_id}/products/{product_id}/locations/{location_id}/minimum-stock` | Set a nonnegative product/location threshold. Without an override, the product's `minimum_stock` is used. |
| `POST /v1/pharmacies/{pharmacy_id}/alerts/reconcile?expiry_days=30` | Reconcile `low_stock`, `out_of_stock`, `near_expiry`, and `expired` alerts from sellable balances; `expiry_days` accepts 30, 60, or 90. |
| `GET /v1/pharmacies/{pharmacy_id}/alerts` | List active alerts. `alert_type` filters a category; `active_only=false` includes resolved history. |

Low stock uses on-hand minus reserved and excludes expired batches. A positive
quantity at or below the per-location threshold is low stock; zero available
quantity is out of stock. Expiry conditions are batch- and location-specific,
so one expired batch does not mark other valid batches expired. Reconciliation
locks the pharmacy's alert scan, inserts only missing active conditions, and
resolves conditions that no longer exist. Repeated and concurrent runs are
safe.

`alerts/reconcile` is currently a staff-triggered backend operation. No periodic
scheduler, push notification delivery, shelf drag-and-drop UI, quick position
reassignment, or alert restocking action has been configured.

Planned resources include remaining inventory adjustments/reservations and
Flutter screens, POS/sales/returns, carts/orders/delivery, prescriptions,
payments/webhooks, reports, staff, settings and notifications.
Sensitive endpoints must verify
Supabase access-token signature, issuer, audience, expiration and subject,
then authorize the derived user and pharmacy. A client-supplied user ID is not
proof of identity.

Use explicit request validation and stable structured errors. Require
idempotency for retryable financial and stock mutations; verify webhook
signatures and calculate amounts server-side. Do not expose purchase costs,
internal notes, privileged data or private files to customer responses.
