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

Other API endpoints are not implemented. Planned resources include authenticated profile and membership,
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
