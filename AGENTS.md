# Agent instructions

Read `docs/IMPLEMENTATION_STATUS.md`, `docs/AGENT_HANDOVER.md`, the relevant
requirements, and the current Git status before modifying this repository.
Resume existing work; never replace it with a new scaffold without checking.
Update the status, handover, changelog, and affected documentation as work
progresses. Record real verification results and blockers, not assumptions.

The owner's 2026-12-18 priorities supersede conflicting database and
implementation priorities in the preserved specifications: use the existing
Supabase project's hosted PostgreSQL as the current primary business database,
behind FastAPI. Docker PostgreSQL remains an alternative, not a second
authority. Preserve authentication and authorization while deferring unfinished
login flows. The client must not hold privileged credentials.

Never inspect or migrate an existing hosted database without the required
credentials and a reviewed, non-destructive schema/migration plan. Run tests
only against a separately provisioned disposable database, never application
data. Document actual access and verification blockers.

Use feature-first Clean Architecture and server-enforced permissions. Critical
inventory, ordering, payment, and financial changes require tested, auditable,
idempotent transactions. Never invent provider integrations or represent demos
as live functionality. Do not ship unverified medicine ordering or payments.

Preserve the audited GreenCare design, English/Arabic localization, RTL,
accessibility, and all four target platforms. Important Dart documentation
comments should be meaningful Arabic; use clear Python docstrings and SQL
comments for non-obvious invariants. Test relevant behavior, preserve existing
work, and never expose secrets, patient data, backups, or real customer records.
Do not reset a database, rewrite history, force-push, deploy, change DNS, or
purchase services without the required authorization.

Supabase's `public` schema has broad default grants to its API roles. Every
new business table must enable RLS and revoke direct API-role and PUBLIC
privileges in the same migration transaction; backend authorization remains
mandatory. Never broaden access to Supabase-managed schemas.
