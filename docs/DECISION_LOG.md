# Decision log

## 2026-12-18: One business database

The supplementary specification overrides the original direct-Supabase data
architecture. PostgreSQL behind FastAPI is the sole business-data authority;
Supabase is primarily used for authentication. This avoids divergent stock
and order sources of truth.

## 2026-12-18: Alembic migration authority

Use Alembic as the ordered migration history. A generated complete SQL
installation artifact must be verified against that history, not edited as a
second independently maintained schema.

## 2026-12-18: Prototype is not an operational backend

The inspected prototype explicitly simulates scanner, checkout and login.
Its visual structure is a reference only; never treat its financial figures,
products, identities or successful demo actions as production truth.
