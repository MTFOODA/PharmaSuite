# Decision log

## 2026-12-18: Supabase-native rebuild

The owner's latest direction supersedes the earlier FastAPI/Alembic/Compose
architecture. The target is Flutter and Supabase only; business data is
authoritative in Supabase PostgreSQL, with RLS and transactional RPC/Edge
Functions. The prior backend is historical reference during the client/data
migration and must not be extended or deleted before dependent functionality
is accounted for.

## 2026-12-18: Isolated application schema

Create a new `greencare` schema rather than replacing `public` objects or
touching Supabase-managed schemas. Every table must enable RLS, deny unintended
direct writes and use tenant-scoped policies. The first migration is local and
has not been applied to the hosted database.

## 2026-12-18: Preserve pharmacy-specific fields

External catalog metadata is separate from pharmacy selling prices, purchase
cost and stock. Custom and imported listings default to draft/unverified;
medicine publication requires verification and compliance approval.

## 2026-12-18: Authentication UI deferred, no authorization bypass

Do not implement sign-in flows in this stage. Feature tests must use an
isolated Supabase environment and fictional Auth users; no anonymous
management permissions or production RLS weakening are acceptable.

## Historical decisions

Previously committed decisions about cost-preserving receipt batches,
location thresholds and atomic stock transfers describe the legacy
FastAPI/Alembic implementation. Reimplement those invariants in Supabase SQL
and verify them before claiming feature parity.
