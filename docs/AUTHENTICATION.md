# Authentication

Supabase Auth is the required identity provider. The specified existing project
URL is recorded in `REQUEST_SUPPLEMENT.md`; do not create a replacement project.
Flutter may receive only the public URL and public client key. Never expose a
service-role key, OAuth client secret, database password or payment secret.

Implement email registration/verification, login, reset, logout, session
restoration and refresh. FastAPI must verify the access token using Supabase's
documented trusted keys and check signature, issuer, audience, expiration and
subject; roles and memberships come from the business database. A customer
must not self-assign staff privileges.

Google OAuth setup requires an authorized Google Cloud project, consent screen,
correct platform client IDs, redirect origins, Android signing fingerprints,
iOS bundle configuration, secure Windows callback support and the Supabase
redirect allowlist. The callback supplied in the supplement must be verified
in the actual Supabase configuration. Configure development/staging/production
separately. No Google flow or authentication has yet been implemented or tested.
