# Authentication

## Current decision

The owner deferred login, registration, Google OAuth, email verification,
password recovery and production callbacks until the business features are
ready. Preserve Supabase Auth as the eventual identity provider, but do not
invent or expose a development authentication bypass.

The first database migration references `auth.users(id)` and derives
authorization from `auth.uid()` plus active rows in
`greencare.pharmacy_memberships`. Clients cannot write memberships directly.
No Auth trigger, account provisioning flow or live identity has been added or
tested in this rebuild.

For development, use a separate Supabase branch/test project and genuine
fictional Auth users with least privilege. Never seed or mutate the hosted
application project for feature tests. Test identities do not grant themselves
pharmacy roles; memberships must be provisioned by an authorized, isolated
administrative process.

## Key handling

The Flutter app may receive only the project URL and public publishable key at
build time. Keep service-role keys, database passwords and OAuth client
secrets out of the client, source control and logs. A public key is not an
authorization mechanism; RLS and SQL permissions remain mandatory.

Google OAuth and all account flows are deferred and must not be reported as
implemented.
