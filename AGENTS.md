# GreenCare agent instructions

2026-12-23 owner refinement: use simple semantic outlined/color-aware icons;
the earlier decorative 3D interface artwork is archived, not bundled at runtime.
Personal sessions stay open until explicit logout/server invalidation. Independent
Supabase passkeys allow fresh verified sign-in after logout; never replay a revoked
session. Mobile installation and hardware testing are deferred at the owner's request.

Use the centralized `PharmaIcon` for all new application-owned interface icons;
read `docs/PHARMA_3D_ICONS.md`. Preserve the brand emblem, meaningful control
shapes and the high-contrast accessibility fallback. Mobile dashboard previews
are capped at three; complete records belong in the protected searchable pages.

The owner's 2026-12-21 scenario request is now applied: Hussam El-Dine and
El-Shaab each have tagged development inventory. The new `elshaab` owner was
explicitly approved with a real mailbox and retains its initial-password gate.
Read `docs/PHARMACY_DEMO_SCENARIOS.md`; do not recreate/reset either owner or
republish synthetic inventory. Local initial credentials are DPAPI-encrypted,
ignored and must never be printed/committed.

The owner's 2026-12-20 attached Light/Dark pharmaceutical glass references now
govern the global visual identity, superseding the earlier flat/charcoal palette.
Use `docs/PHARMA_GLASS_DESIGN.md`, shared PharmaVisuals/PharmaBackground and glass
components. Preserve existing business logic, Auth/RLS, the PharmaSuite emblem,
and the account-preserving customer view. Generated artwork is decorative only.

Latest owner direction (2026-12-19) authorizes implementing real Supabase Auth,
admin-provisioned pharmacy-owner/staff accounts, password changes, optional Google
identity linking and mobile biometric session unlock. It also authorizes deployment
to the existing Cloudflare `pharmasuite` Worker (renamed by the owner on 2026-12-20).
The repository is now `MTFOODA/PharmaSuite`, and the product name is PharmaSuite.
This supersedes authentication
deferral and deployment restrictions below for this explicitly requested scope.
Disable public registration when removing email-confirmation requirements; use
Auth Admin APIs for approved account creation, never write auth.users directly.
Keep account passwords and privileged keys out of source and logs.

Before each task, read this file, `docs/IMPLEMENTATION_STATUS.md`,
`docs/AGENT_HANDOVER.md`, the relevant requirements and Git status. Continue
from the first incomplete task. Preserve useful work and user files. Record
actual checks, blockers and next steps in the status, handover and changelog.

## Architecture

The owner's 2026-12-18 rebuild decision supersedes all earlier backend
architecture requirements: Flutter/Dart with Supabase Flutter, Supabase
PostgreSQL/Data API/RPC/Edge Functions/Storage/Realtime/RLS, and Cloudflare
static web hosting. Do not add, extend or rely on FastAPI, Python, Docker,
Alembic or a separate backend service. Existing backend code is historical
reference only until its exclusive files are removed as part of this migration.
Use feature-first Clean Architecture, BLoC/Cubit, GoRouter, GetIt, and the
approved design. Authentication UI remains deferred; never weaken production
RLS or invent anonymous management access for development.

## Database and security

Use the existing Supabase project only. Inspect it before writes. Keep new
application objects in a dedicated `greencare` schema and do not touch
Supabase-managed schemas, unrelated records, roles, Auth, Vault or Storage.
The project has broad default grants in `public`; every application table must
enable RLS, use tenant-scoped policies, and revoke unintended direct writes.
Transactional inventory, purchasing, order and financial mutations belong in
audited, idempotent PostgreSQL functions with safe `search_path`, narrow
execution grants and server-derived identity. Never put database credentials,
service-role keys, test bypasses or private data in Flutter or Git.

Do not reset or destructively change the hosted project. Never migrate until
the current database state, migration plan and grants are verified.
The owner's latest 2026-12-18 decision designates the existing project for
development: additive migrations and scoped, non-destructive integration tests
are authorized there. Use isolated test records and clean up only those records.
Do not create paid branches, purchase infrastructure, reset schemas, or run
destructive rollback/reapply tests. Final authentication UI remains deferred;
real identity authorization and RLS are still required for protected workflows.
The owner explicitly authorized deleting only the identified EFS archive and
checksum after the new Supabase configuration is verified, despite no
alternate full backup. Do not delete before that end-to-end verification or
delete any other backup.

## Engineering

Keep English/Arabic, RTL/LTR, accessibility, light/dark and all four Flutter
platforms. Add meaningful Arabic Dart documentation and SQL comments for
non-obvious invariants. Use existing tooling. Do not represent static fixtures,
mock API providers, simulated payments, or unverified medicine data as live.
Do not rewrite Git history, force-push, deploy, change DNS or purchase
infrastructure without explicit authorization.
