# Integrate PharmaSuite runtime, pharmacy operations and passkey sign-in

Base: main; head: development/supabase-runtime; state: Draft.

Current extension: account-persistent pharmacy Favorites now reuse the existing
RLS table with protected desired-state RPCs, bilingual search/paging and current
price/stock projections. Hosted rollback/isolation/retry/price tests pass;
199 Flutter tests pass / three opt-in live skips. Full customer checkout/order
processing remains incomplete. Migration count is now17, still43 application tables.

The branch connects the existing Flutter app to Supabase-native accounts and
pharmacy operations without a standalone backend. Admin/owner-provisioned accounts,
initial-password gates, linked Google, durable personal sessions and audited
same-pharmacy staff switching retain server-derived permissions. Independent
passkeys now create a fresh verified session after logout; no revoked token or
password is cached for biometric login. Device verification may use biometrics
or screen PIN. Experimental SDK integration is isolated and unsupported iOS
passkey setup remains gated.

The approved pharmaceutical Light/Dark glass theme, preserved emblem, semantic
outlined controls, responsive navigation, two-column phone metrics and searchable
server-paged alert/order pages share one design system. The sales curve supports
mouse/touch/keyboard selection with moving actual-day tooltip and reduced-motion
aware counters. Settings embeds location summary/add form and offers explicit
foreground GPS/manual coordinates with radius or named-area delivery preferences.

Existing POS, stock, prices, offers, receiving and immutable receipts use protected
RPCs, exact money, transactional stock and idempotency. Seventeen additive migrations
preserve 43 RLS tables and prior API signatures. The latest owner-only settings
extension passed hosted rollback, invalid-input, retry, cross-tenant and postflight
checks. No schema/account reset, public management bypass, paid infrastructure or
DNS change. Provider updates do not overwrite pharmacy selling prices.

Previously approved Hussam/El-Shaab tagged scenario inventories remain development
records. Training revenue stays separate from genuine sales; synthetic/unverified
products cannot be silently published or presented as authoritative Egyptian data.
Existing accounts and their credentials were preserved.

Validation: clean analysis, 199 Flutter tests pass / three opt-in live skips,
eight Node tests pass, Web/Windows/Android builds and 13 hosted asset checks pass.
Delivered Worker/CI IDs are in AGENT_HANDOVER.md. Tests include
mocked Auth/WebAuthn ceremonies and Edge authorization, plus scoped hosted SQL
rollback tests. Web release, Windows debug and Android debug are build targets;
physical mobile installation/testing is deferred at the owner's request. Latest
sixteen earlier refinement captures, twelve new Favorites captures and the
every-screen checklist are labelled fictional
regression evidence, not live Figma side-by-side acceptance.

Remaining: direct visual/motion parity and native passkey acceptance, iOS/macOS
setup, appropriately licensed verified Egyptian medicine/price coverage, full
persistent customer checkout and complete order processing. This PR is
a reviewable development milestone, not a claim that the whole product is complete.

Preserve repository protections; do not force-push or merge automatically.
Comparison: https://github.com/MTFOODA/PharmaSuite/compare/main...development/supabase-runtime?expand=1

Created Draft PR: https://github.com/MTFOODA/PharmaSuite/pull/1
