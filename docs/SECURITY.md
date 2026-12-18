# Security

This is a security plan, not a completed security assessment. Keep secrets,
real customer records, prescriptions, database backups and payment details out
of Git. Never trust roles, identity, prices, eligibility, delivery coverage or
payment success provided by the client.

Hosted database URLs are backend-only and require certificate and hostname
verification (`sslmode=verify-full`). Supply a trusted root certificate for
the actual endpoint and use separate least-privilege application, migration and
disposable-test credentials. URL configuration errors and database failures
produce sanitized readiness responses. The development `POSTGRES_*` alternative
does not itself enforce TLS and must not be used as a hosted connection
shortcut. Do not expose development sessions publicly or seed them into a
shared application database.
The development-session flag does not independently prove a network is private;
loopback binding and network restrictions must be enforced by deployment
configuration. Further hardening is needed before using this mode outside the
documented local Compose setup.

Read-only hosted inspection found default table grants to `anon` and
`authenticated`. Revision `20261218_07`, tested only in disposable
PostgreSQL, enables RLS without public policies and revokes `PUBLIC` and both
API roles' direct privileges on every existing GreenCare table and the Alembic
version table. `TRUNCATE` is not protected by RLS alone, so revocation is
essential. Future tables must receive equivalent protections within their
creation transaction. Supabase-managed schemas and the role's global default
privileges are not modified. Table owners bypass RLS; backend tenant/role
checks remain authoritative. Hosted application of these protections and a
least-privilege backend role remain pending.

Verify Supabase tokens and enforce tenant-scoped authorization server-side.
Public registration must not grant staff roles. Restrict PostgreSQL to private
network access and use least-privilege database roles. Store prescription files
privately, validate uploads, authorize short-lived access and audit safe
metadata without logging prescription contents, passwords or tokens.

The current Compose file is local-development infrastructure only: the API is
loopback-bound, PostgreSQL is not host-published, and the development database
user is an initialization superuser. Do not use this identity in production.
The health endpoints are public. The identity endpoint verifies asymmetric
Supabase tokens but does not check online session revocation. Read-only
pharmacy endpoints query active membership for the verified subject and do not
reveal inaccessible pharmacies. Catalog, inventory, shelf, threshold, and alert
endpoints enforce role allowlists in their request transactions. This is not a
security audit.
Profile provisioning derives its ID only from the verified token, rejects
unexpected fields and creates no membership; it commits before reporting
success. It is not a substitute for Supabase registration or session
revocation.
Future mutations must check and lock authorization within the same transaction
as the protected change, rather than relying solely on a prior read.

The catalog/inventory schema uses tenant-composite foreign keys, exact decimal
money, nonnegative balance and reservation constraints, and a database trigger
that prevents updating or deleting stock-movement ledger rows. These schema
controls are not a substitute for backend authorization, operational audit
review, or transactional stock APIs. Catalog routes verify and lock the active
pharmacy membership in the same transaction and allow only owners and
pharmacists. Product creation defaults to unverified draft state, and the API
does not permit marking medicine verification directly. Global reference
search returns only locally stored verified rows; no external provider is
integrated. Inventory receipts authorize owners, pharmacists, or warehouse
employees inside the transaction, lock idempotency keys, store exact receipt
cost, and atomically create balances and append-only movements. Availability
excludes expired batches, reservations, and inactive locations. Position,
threshold, and alert routes enforce tenant membership; reconciliation is
transaction-locked and derives conditions from database balances. Alert
delivery is manual, and no notification credentials or scheduler are
configured. No real product, batch, or customer data has been loaded.
Stock transfers authorize owner, pharmacist, or warehouse roles in-transaction,
lock the idempotency key and endpoint locations in a deterministic order,
exclude expired/reserved stock, and atomically update position balances with
paired append-only movement rows.

Use atomic, audited and idempotent stock/financial operations; exact monetary
values; provider-verified webhook signatures; and explicit error responses.
Disable unverified payment and regulated medicine ordering in production.
Obtain appropriate professional and legal review before enabling dispensing.
