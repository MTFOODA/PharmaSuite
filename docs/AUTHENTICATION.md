# Authentication

Supabase Auth is the required identity provider. The specified existing project
URL is recorded in `REQUEST_SUPPLEMENT.md`; do not create a replacement project.
Flutter may receive only the public URL and public client key. Never expose a
service-role key, OAuth client secret, database password or payment secret.

The backend now verifies ES256/RS256 access tokens using the configured
project's HTTPS JWKS endpoint. It checks key ID/algorithm, signature, issuer,
audience, expiry, UUID subject and `authenticated` role; the key set is cached
for five minutes. `GET /v1/me` returns only the verified UUID. Missing or
invalid tokens fail closed; key-discovery outages return 503. Unit tests use
generated test keys, not live accounts.

The configured project's public JWKS advertised an ES256 key on 2026-12-18.
That observation does not establish which key signs active user sessions.
Supabase HS256 tokens remain rejected; Supabase recommends server-side Auth
verification for shared-secret tokens. Verify the project's actual signing
configuration and test a real access token before relying on this endpoint.
Local JWT verification does not check whether a session was subsequently
revoked; define and test the required revocation policy before production.
See [Supabase JWT verification](https://supabase.com/docs/guides/auth/jwts).

Local development has a separate HS256-only path. It is enabled only when
`APP_ENV=development` and `GREENCARE_DEV_SESSIONS_ENABLED=true`; its issuer,
audience, key ID and required `dev` claim differ from Supabase tokens. The
development API issues one-hour synthetic customer, owner, pharmacist, cashier,
and warehouse sessions from `POST /v1/dev/sessions`. It creates deterministic
fictional profiles and an isolated demo pharmacy; staff permissions still
come from active database memberships and the normal backend role guards.
Local Compose binds the API to `127.0.0.1`. Outside development, the endpoint
returns 404 and the token verifier rejects these tokens; unset or use
`APP_ENV=production` and disable the feature for production. An unset
development secret is generated in process memory and is not logged or stored.

At the project owner's direction, unfinished account workflows are temporarily
deferred until core business features are functional: email
registration/verification, login, reset, logout, session restoration, refresh,
account linking, and live-provider verification. Preserve all existing
authentication and authorization code. Read-only pharmacy endpoints now look up active
business-database memberships using the verified subject. Their reusable
role guard requires an explicit allowlist, but operational permissions and
membership administration are not yet implemented. A customer cannot
self-assign staff privileges through these read-only endpoints. Future
mutations must authorize within the same appropriately locked transaction;
the read-only guard alone does not guarantee that a role remains valid.

An authenticated user can provision and read a business profile for the
verified token subject. Provisioning is transactional and idempotent, rejects
unknown fields, and cannot create a staff membership. Repeating the request
does not update an existing name; profile editing remains unimplemented. This
does not create a Supabase identity or establish that a live session works.

Google OAuth setup requires an authorized Google Cloud project, consent screen,
correct platform client IDs, redirect origins, Android signing fingerprints,
iOS bundle configuration, secure Windows callback support and the Supabase
redirect allowlist. The callback supplied in the supplement must be verified
in the actual Supabase configuration. Configure development/staging/production
separately. No Google flow or authentication has yet been implemented or tested.
