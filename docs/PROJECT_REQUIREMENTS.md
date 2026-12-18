# Project requirements

The complete original functional and non-functional requirements are preserved
in [the master specification](REQUEST_MASTER.md) and
[the mandatory supplement](REQUEST_SUPPLEMENT.md). The supplement overrides
conflicting technical architecture in the master; it does not remove the
requested product features. Both documents are part of the baseline and should
be consulted for acceptance criteria rather than treating this summary as a
replacement.

The owner updated priorities on 2026-12-18: the existing Supabase project's
hosted PostgreSQL is the current primary business database behind FastAPI;
Docker PostgreSQL remains an alternative. Unfinished login, registration and
OAuth flows are deferred, not removed. Preserve existing authentication and
server authorization. This update overrides conflicting infrastructure and
implementation priorities in the preserved specifications.

## Product scope

- One secure, synchronized application with pharmacy-management and customer
  experiences, targeting Android, iOS, Windows, and Web.
- Management: dashboard, POS, orders, batch inventory, smart shelves, product
  catalog, stock alerts, suppliers, purchases, reports, staff, and settings.
- Customer: shop, categories, product details, favorites, cart, checkout,
  delivery, orders, profile, and controlled prescription workflows.
- Fully localized English/Arabic, RTL/LTR, accessible light/dark layouts and
  behavior reflecting the [approved prototype](https://dairy-cover-39318921.figma.site/).

## Essential invariants

- One PostgreSQL database is authoritative for each deployment. Flutter calls
  FastAPI over HTTPS; the current target is Supabase-hosted PostgreSQL, not a
  separate duplicate stock database.
- Validate Supabase tokens and enforce tenant, membership, and role permissions
  at every relevant server boundary. Public registration cannot grant staff
  permissions. Private prescription files require authorized access.
- Maintain batch/location balances and an auditable movement ledger. FEFO
  allocation, reservation, expiry exclusion, row locking, idempotency, and
  atomic stock transitions are required to prevent overselling or duplicate
  deduction. Store money as exact amounts and preserve historical prices/costs.
- Recalculate cart prices, order totals, coverage, eligibility, and payment
  amounts on the server. A customer-entered payment reference is never proof
  of payment. Enable provider payments only after authorized, verified
  integration; prescription and restricted products must obey legal controls.
- No production deployment, paid infrastructure, DNS changes, real credentials,
  personal data, or sensitive database backups without appropriate approval.
- Each task must have an explicit status, dependencies, verification, and
  handover. CI, migrations, documentation, and platform-specific builds are
  required before release; unrun tests and builds must be reported honestly.
