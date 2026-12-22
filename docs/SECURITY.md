# Security

This is a security design baseline, not a completed security audit.

2026-12-22: native sessions use OS secure storage, Web retains SDK browser
storage; explicit logout clears the local session and optional biometric lock
survives restart. Staff switching requires the selected password and both active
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

The first migration encodes RLS and grants but has not been executed or tested
on PostgreSQL. Hosted database access remains read-only. No isolated Supabase
branch/test project, public client key, RLS impersonation test, RPC transaction
test or full security review is available. The historical EFS archive has not
been restore-tested and is the only known full backup.

Do not create a development bypass. Use isolated fictional Auth identities
and memberships for testing. The owner explicitly authorized deleting only
the named archive and checksum after new Supabase configuration verification,
despite no alternate full backup; the current local CLI config check is not
end-to-end verification. Do not delete before that condition or apply a hosted
migration before target-object and authorization gates pass.
