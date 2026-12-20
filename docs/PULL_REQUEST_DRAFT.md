# Add PharmaSuite accounts, pharmacy operations and pharmaceutical glass UI

Base: `main`; head: `development/supabase-runtime`; state: Draft.

Latest UI scope: the owner's pharmaceutical Light/Dark references are implemented
through a central ThemeExtension and nine shared glass components across all 17
existing destinations, account screens and dialogs. Preserved/refined 3D branding,
generated peripheral pharmacy artwork, grouped bounded blur, responsive framing,
official animations 3.0.0, reduced motion, hover/press, stagger and skeletons.
Existing business callbacks, Auth/RLS and database structures are unchanged by
this presentation batch. Admin customer view uses the existing safe storefront
RPC with search/pagination, real EGP offer labels and visit-only favorites;
returning preserves the same identity and role.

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
`e50e1995-dfba-4b3b-85c0-9258477213cf`. Manual deployment does not update Cloudflare
Git build settings; dashboard configuration remains a separate acceptance item.

Validation: clean analysis; 101 local tests pass / three live skips; release Web
and Android debug builds pass. Ten local/hosted migrations and combined SQL match.
Implementation milestone `d6419fb` is pushed; remote CI run `50678876533` passed
formatting, analysis, all tests, Web build and SQL artifact synchronization.
Thirteen hosted Auth/initial-gate checks pass. Positive isolated hierarchy,
purchasing, idempotency, role, tenant and provisioning SQL checks pass; application
fixtures rolled back and only three tagged Auth users deleted. Postflight shows
zero test records, zero tables without RLS and zero exposed app definer bodies.
Nine deployed HTTP/asset checks cover exact release-byte matches including both
new backgrounds. Saved 92 labelled before/after widget renders; fixed mobile
overlay clipping and tested RTL, reduced motion and nested blur. No paid
infrastructure, schema reset, DNS change, main merge or forced push.

Keep as draft: Google consent/callback, successful password-change acceptance and
Android hardware biometrics remain pending. Windows requires plugin symlink
support/Developer Mode; iOS requires macOS. Direct live-browser/reference motion
comparison is pending because visual hosts are unavailable; widget images do
not establish device acceptance. The 1,000 community medicine candidates remain unverified; pharmacist
review transitions and transaction workflows are incomplete. No all-screen visual
completion or authoritative Egyptian medicine database is claimed.

Earlier PR creation through the connector returned 403. Use only normal available
permissions; preserve main protection and do not change integration permissions.

[Open branch comparison](https://github.com/MTFOODA/PharmaSuite/compare/main...development/supabase-runtime?expand=1)
