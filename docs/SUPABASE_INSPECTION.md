# Supabase management inspection — 2026-12-18

## Post-migration development verification

The owner subsequently authorized additive integration on this existing project
and prohibited paid branches. Three migrations are now tracked/applied. All
11 application tables have RLS; the exact non-destructive test fixtures were
confirmed absent after rollback. The Data API now exposes `greencare` in addition
to the preserved `public`/`graphql_public`. Auth settings remained unchanged.
The public catalog returns 39 imported, attributed Open Beauty Facts records.
Auth user count is zero. Hosted advisors reported pre-existing
`public.rls_auto_enable()` execution grants; no unrelated object was changed.
The pre-migration inventory below remains a historical before-state.

Read-only inspection succeeded using the existing official CLI login. No direct
PostgreSQL/password connection was retried. No hosted changes were made.

## Observed state

- Linked reference: `ughstqmynlougwlwsbgm`; status `ACTIVE_HEALTHY`.
- Dashboard name: `Pharmacy's Project`, rather than the requested display name
  `Pharmacy Suite`; the reference and URL match. No rename was performed.
- PostgreSQL version reported by management: `17.12.0.010`.
- Neither `greencare` nor `greencare_private` exists.
- There are no ordinary tables in `public`.
- `supabase_migrations.schema_migrations` is absent.
- Installed extensions include `plpgsql`, `pg_stat_statements`, `uuid-ossp`,
  `pgcrypto`, and `supabase_vault`.
- `public` default privileges grant broad table, sequence and function access
  to `anon`, `authenticated`, and `service_role`. Preserve unrelated privileges;
  isolate GreenCare and explicitly revoke unintended access to its objects.
- Branch listing returned an empty list. No isolated validation target exists.

## Reproduction

Discover the installed CLI's flags first with `supabase db query --help` and
`supabase branches list --help`. The checked CLI supports management queries:

```powershell
supabase projects list
supabase branches list --remote=ughstqmynlougwlwsbgm
supabase db query --remote=ughstqmynlougwlwsbgm --read-only --file database/inspect_supabase.sql
```

These commands do not request API keys, print credentials, or read application
records. The SQL file records only relevant metadata. Local configuration may
require permission to access the CLI's user configuration directory.

## Next gate

The initial migration is still unexecuted. Before applying it to the existing
project, validate installation, constraints, grants, RLS, unauthorized and
cross-tenant calls, duplicate selection, exact pricing, draft publication
guards, and rollback/reapply on an isolated branch with fictional identities.
Do not use either of the other projects accessible to the login.

A temporary branch would be new infrastructure. Obtain explicit approval for
its usage charges and lifecycle before creation; do not upgrade the plan.
[Supabase's current billing documentation](https://supabase.com/docs/guides/platform/manage-your-usage/branching)
lists Micro branch compute starting at USD 0.01344/hour plus other usage, and
states that branches are outside the Spend Cap. No branch was purchased or
created during this checkpoint.
