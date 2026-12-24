# Security

This is a security design baseline, not a completed security audit.

2026-12-23: native sessions use OS secure storage, Web retains SDK browser
storage. Sessions stay open until explicit logout/server invalidation; no automatic
restart/background lock. Independent Supabase passkeys issue a fresh session
after device verification (biometrics or PIN), never revoked-token replay.
Only account/credential IDs are retained separately, not passwords or tokens.
Staff switching requires the selected password and both active
memberships; an Edge-derived actor/service-only authorizer audits the attempt.
No passwords or multiple staff sessions are cached for bypass. New account
identity recreates page state; stale loads cannot restore the previous account.
See [implementation and acceptance boundaries](SHARED_DEVICE_ACCOUNTS.md).

2026-12-20: real Supabase Auth now owns credentials. Application accounts contain
usernames/roles, never password copies. Public signup is disabled when email
confirmation is disabled. Service-only provisioning RPCs are called by
identity-verifying Edge Functions; user_metadata is not an authorization source.
Initial-password gates apply server-side. Old-password change and optional
Android biometric session storage are documented in `PHARMASUITE_DEPLOYMENT.md`.
All 43 application tables have RLS; elevated bodies remain private. The public
Flutter configuration includes only a publishable key and project URL.

## Database and identity

- Use the dedicated `greencare` schema; never modify Supabase-managed schemas
  or unrelated records.
- Enable RLS on every application table. Policies must derive identity from
  `auth.uid()` and active pharmacy membership, never client-supplied roles or
  user IDs.
- Direct writes are revoked for `PUBLIC`, `anon` and `authenticated`; expose
  only narrow RPCs with in-function tenant/role checks and `search_path = ''`.
- Keep membership administration, prices, costs and inventory mutations
  server-authoritative. Critical operations require transactions, exact
  numeric money, idempotency, append-only audit and concurrency tests.
- Never publish unverified/restricted medicines. A product listing begins as
  draft and unverified, and medicine publication requires compliance approval.
- Flutter may contain only a public publishable key. Never store database
  credentials, Supabase service-role keys, payment secrets or provider secrets
  in client code or Git.

## Verification state

Seventeen additive migrations are applied to the existing development project.
All 43 application tables retain RLS and revoked direct writes. Latest delivery
coverage uses an invoker wrapper, private identity/owner checks, empty search_path,
exact fees, bounded geometry and audited idempotency. Hosted rollback tests cover
radius/areas, retries, invalid shapes, owner-only and cross-tenant rejection;
postflight found no test records remaining. Anonymous mutation returned 401/42501.

Advisors retain three pre-existing warnings: unrelated public.rls_auto_enable
definer grants to anon/authenticated and disabled leaked-password protection
(paid feature). No unrelated grants or paid settings were changed. Internal
deny-all RLS tables are intentionally accessed through narrow functions only.
This is not an independent security audit or real-device passkey acceptance.
Customer Favorites reuse the existing RLS table through identity-derived RPCs;
active-account/initial-password gates apply. Absolute desired-state operations
are retry-safe; both RPCs deny anonymous access. Saved products reuse the current
safe storefront projection and cannot expose unverified/unpublished/demo items.
Hosted rollback tests cover account isolation, pharmacy product identity, paging
and current prices. No local favorite price snapshot is treated as a sale quote.
Never reset accounts or weaken RLS. Archive deletion still requires the owner's
specifically named scope and end-to-end verification; no backup was deleted here.
