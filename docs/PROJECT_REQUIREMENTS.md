# Project requirements

Owner update, 2026-12-19/20: the product/repository is now PharmaSuite. Real
Supabase Auth, username/password account provisioning by platform admin/owners,
old-password changes, optional Google identity linking and Android biometric
session unlock are authorized now, superseding the older deferral below.
Public signup stays disabled; provisioned accounts need no email confirmation.
Deployment to the existing Cloudflare `pharmasuite` Worker is authorized; no
paid infrastructure, forced pushes, automatic main merge or DNS change.

The complete original functional and non-functional requirements are preserved
in [the master specification](REQUEST_MASTER.md) and
[the mandatory supplement](REQUEST_SUPPLEMENT.md). The supplement overrides
conflicting technical architecture in the master; it does not remove the
requested product features. Both documents are part of the baseline and should
be consulted for acceptance criteria rather than treating this summary as a
replacement.

The owner's latest 2026-12-18 direction replaces the FastAPI/Alembic/Docker
architecture with Flutter and Supabase-native services. Supabase PostgreSQL is
the sole business-data authority; use its Database, RPC, RLS, Edge Functions,
Storage and Realtime as appropriate. Login, registration and OAuth UI remain
deferred. This update supersedes earlier architecture paragraphs below and in
the preserved specification files; those originals remain for historical
requirements and feature acceptance criteria.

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

- One Supabase PostgreSQL database is authoritative. Flutter uses the
  Supabase SDK; no traditional backend or local database is required by the
  target architecture.
- Enforce tenant, membership and role permissions through RLS and narrowly
  granted transactional RPC functions. Public registration cannot grant staff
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

## Rebuild-specific safety gates

- Keep all new GreenCare objects in an isolated `greencare` schema and do not
  change Supabase-managed schemas or unrelated records.
- Never apply migrations or run tests against the application database before
  read-only inspection, isolated Supabase branch/project verification, reviewed
  recovery handling and explicit authorization.
- The owner authorized deleting only the specifically identified encrypted
  archive and checksum after the new Supabase configuration is verified,
  despite no alternate full backup. Do not delete before that verification or
  expose/commit any backup.
- Do not remove legacy code until references and replacement parity are
  explicitly tracked, but do not extend the obsolete Python implementation.
