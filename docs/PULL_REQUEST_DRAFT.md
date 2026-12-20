# Add PharmaSuite accounts, live pharmacy operations and branded deployment

Base: `main`; head: `development/supabase-runtime`; state: Draft.

The branch adds the owner-authorized account workflow: username/password login,
mandatory initial change, old-password verification, platform pharmacy/owner
provisioning, owner staff provisioning, optional Google linking and Android
biometric session unlock. Public signup is disabled; provisioned users need no
email confirmation. Edge Functions verify real identities and derive roles on
the server. Credentials remain outside Flutter and Git.

Three additive migrations extend the pricing/catalog foundation to 43 RLS tables
and protected inventory, supplier, receiving and storage RPCs. Receiving is exact
EGP, atomic and request-idempotent. Immutable order snapshot tables exist; full
checkout/POS/receipt/reporting workflows remain incomplete. Real Supabase Flutter
repositories replace historical HTTP adapters in the authenticated runtime.

Renamed product/origin to PharmaSuite and added the generated 3D logo, shared
brand widget, native/PWA icons and pinned Cloudflare build configuration.
Published https://pharmasuite.mtfooda.workers.dev, version
`f2e5199d-29fe-43c1-9ff5-2b80b07b98ff`. Manual deployment does not update Cloudflare
Git build settings; dashboard configuration remains a separate acceptance item.

Validation: clean analysis; 77 local tests pass / three live skips; release Web
and Android debug builds pass. Ten local/hosted migrations and combined SQL match.
Thirteen hosted Auth/initial-gate checks pass. Positive isolated hierarchy,
purchasing, idempotency, role, tenant and provisioning SQL checks pass; application
fixtures rolled back and only three tagged Auth users deleted. Postflight shows
zero test records, zero tables without RLS and zero exposed app definer bodies.
Seven deployed HTTP/asset checks pass with exact release-byte matches. No paid
infrastructure, schema reset, DNS change, main merge or forced push.

Keep as draft: Google consent/callback, successful password-change acceptance and
Android hardware biometrics remain pending. Windows/iOS require their toolchains.
Direct all-screen Figma/motion comparison is pending because visual hosts are
unavailable. The 1,000 community medicine candidates remain unverified; pharmacist
review transitions and transaction workflows are incomplete. No all-screen visual
completion or authoritative Egyptian medicine database is claimed.

Earlier PR creation through the connector returned 403. Use only normal available
permissions; preserve main protection and do not change integration permissions.

[Open branch comparison](https://github.com/MTFOODA/PharmaSuite/compare/main...development/supabase-runtime?expand=1)
