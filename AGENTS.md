# Agent instructions

Read `docs/IMPLEMENTATION_STATUS.md`, `docs/AGENT_HANDOVER.md`, the relevant
requirements, and the current Git status before modifying this repository.
Resume existing work; never replace it with a new scaffold without checking.
Update the status, handover, changelog, and affected documentation as work
progresses. Record real verification results and blockers, not assumptions.

The supplement in `docs/REQUEST_SUPPLEMENT.md` overrides conflicting
architecture requirements in `docs/REQUEST_MASTER.md`. Business data belongs
in the authoritative PostgreSQL database behind FastAPI; Supabase is primarily
the identity provider. The client must not hold privileged credentials.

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
