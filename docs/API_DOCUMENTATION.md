# API documentation

No API endpoints are implemented yet. Do not interpret names below as existing
routes or contracts. FastAPI's generated OpenAPI should become the source of
truth once an implementation exists.

Planned resources include health, authenticated profile and membership,
catalog/search, inventory/batches/transfers, shelves, suppliers/purchases,
POS/sales/returns, carts/orders/delivery, prescriptions, payments/webhooks,
reports, staff, settings and notifications. Sensitive endpoints must verify
Supabase access-token signature, issuer, audience, expiration and subject,
then authorize the derived user and pharmacy. A client-supplied user ID is not
proof of identity.

Use explicit request validation and stable structured errors. Require
idempotency for retryable financial and stock mutations; verify webhook
signatures and calculate amounts server-side. Do not expose purchase costs,
internal notes, privileged data or private files to customer responses.
