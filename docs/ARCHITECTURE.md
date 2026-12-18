# Architecture

## Target

```text
Flutter (Android / iOS / Windows / Web)
  feature-first Clean Architecture, BLoC/Cubit, GoRouter, GetIt
        |
        | Supabase Flutter SDK / user access token
        v
Supabase Auth + PostgREST + RLS-protected `greencare` schema
        |
        +-- transactional PostgreSQL RPC functions
        +-- TypeScript Edge Functions for authorized external integrations
        +-- private Storage and Realtime when implemented

Cloudflare: static Flutter Web hosting only (not configured or deployed)
```

There is no standalone backend server, Docker, local database or privileged
client connection in the target design. PostgreSQL is the authoritative
business-data store. Database constraints, RLS and narrowly granted RPC
functions enforce tenant boundaries and business transitions. Critical
inventory, ordering and financial changes must be atomic, auditable,
idempotent and concurrency-tested.

## Current migration state

Current runtime: official Supabase Flutter SDK initialized from public defines,
Supabase-only DI, and public reference catalog browsing. Three catalog migrations
are applied, all 11 tables have RLS, scoped hosted SQL tests pass, and live public
SDK search/pagination/denial tests pass. Real Open Beauty Facts data is manually
synchronized with attribution into a separate unverified reference dataset.
Protected management identity/success paths and SB02 business RPCs remain
unfinished. The older scaffold-only paragraphs below are historical.

The Supabase Flutter package and CLI project configuration are present. The
first SQL migration creates `greencare` / `greencare_private`, identity and
membership foundations, provider provenance, categories and pharmacy catalog
records, RLS, and draft-only custom product/category RPCs. The migration and
combined SQL artifact have not been executed against Supabase or an isolated
database.

The existing Flutter app still has HTTP/Dio repositories that call legacy
FastAPI routes and debug session screens. These are transitional, not part of
the target. Replace repositories and session context in tested feature slices
before removing legacy files. Authentication UI remains intentionally
deferred, so a valid Supabase test identity and isolated environment are
required to exercise protected production policies.

## Data/security boundaries

- Business data belongs only in the dedicated `greencare` schema.
- Supabase-managed schemas and unrelated data are out of scope.
- New tables enable RLS and expose no direct API-role writes. Mutations use
  reviewed RPC functions with explicit role checks and safe `search_path`.
- Pharmacy prices, purchase costs and stock remain pharmacy-specific; provider
  synchronization must not overwrite those values.
- A new product is unverified and draft. Medicines cannot be published without
  verification and compliance approval.
- External catalog providers, payments and regulated ordering remain blocked
  until authorized access, tested integration and required review exist.

## Migration and deployment

`supabase/migrations/` is the ordered migration source. Generate the
distribution artifact with `scripts/sync_database_migration.ps1`; verify it
with `-Verify`. Hosted changes require an isolated Supabase branch/test
project, verified recovery, a reviewed migration and explicit authorization.
Cloudflare Pages is a future static frontend target only. No deployment, DNS
change or external service has been configured.
