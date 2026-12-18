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
caller's `role`. A reusable backend dependency can restrict a future endpoint to
explicitly permitted staff roles, returning `403` for an active member with an
insufficient role. No operational endpoint or membership administration is
implemented. Mutation endpoints must additionally keep authorization and
changes in a transaction with appropriate locking and audit controls.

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
