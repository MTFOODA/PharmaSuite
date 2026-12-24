# Implementation status

## Account-persistent customer favorites — 2026-12-24 (latest)

- Replaced visit-only bookmarks with Supabase-backed account/pharmacy favorites
  in the real customer view. Shared current-price/stock projection, bilingual
  search and server pagination; hidden/unverified/synthetic products stay hidden.
- Absolute save/remove requests safely retry ambiguous responses, disable repeated
  taps and discard stale pharmacy/account UI. No account or token duplication.
- Migration 17 applied to the existing favorites table, keeping RLS/direct writes
  protected and preserving the old storefront RPC signature. Hosted rollback
  integration and postflight pass; both new anonymous Data API calls reject401.
- Prior source/docs CI on `35d99a9` passed for push and PR; no merge. Current
  favorite batch delivery checks follow in handover. Phone testing still deferred.
- Analysis clean;199 Flutter tests pass / three opt-in live skips. Web release
  and Windows debug builds pass. Twelve new labelled captures cover both themes/
  languages and all three required dimensions; no direct Figma parity claimed.
- Published Worker `f89a480d-c4f3-4c9e-af31-73266be690ee`; all13 deployed asset/
  HTTP checks pass. Final Windows app opened/responding with saved ready account.
- Source `293ab05` pushed; both [push CI](https://github.com/MTFOODA/PharmaSuite/actions/runs/51512421947)
  and [PR CI](https://github.com/MTFOODA/PharmaSuite/actions/runs/51512426904) pass.
  Android debug APK build passes too; no phone installation or test performed.
- [Feature rules](CUSTOMER_FAVORITES.md). Direct Figma comparison remains blocked
  by unavailable native pipe/browser host; full customer checkout/order processing
  and verified licensed Egyptian catalog coverage remain incomplete.

## Passkey sign-in, semantic controls and delivery coverage — 2026-12-23 (latest)

- Personal sessions stay open across restarts/backgrounding until explicit logout
  or server invalidation. Independent Supabase passkeys support fresh post-logout
  sign-in with required device verification; no revoked token/password replay.
  Account-scoped credential IDs survive staff switching and isolated revocation.
- Replaced decorative interface images with semantic outlined shared icons;
  emblem and transparent Google G retained. Interactive smooth sales chart moves
  actual-day marker/tooltip in both axes; numeric counters honor reduced motion.
- Settings now embeds location statistics/add-location form instead of five
  duplicate routes. Foreground current location/manual coordinates and radius
  or named-area coverage are connected to protected owner-only Supabase RPCs.
- Migration 16 applied after preflight; scoped hosted rollback tests and postflight
  pass (zero fixture leftovers/missing RLS/direct settings writes). Anonymous new
  RPC rejects mutation. Three pre-existing advisor warnings remain documented.
- Latest sixteen dashboard/records widget captures and every-screen acceptance
  checklist: [report](visual-verification/refinement-2026-12-23/README.md).
  Direct Figma/runtime comparison unavailable; visual parity remains pending.
  Physical phone installation/testing deferred explicitly. iOS needs macOS and
  genuine Apple Associated Domains for passkeys. Verified Egypt catalog/licensed
  sources, full customer checkout/favorites/order processing remain incomplete.
- Final analysis clean; 196 Flutter tests pass / three opt-in live skips, eight
  Node tests pass. Web release, Windows debug and Android debug APK builds pass.
  Windows opened/responding with saved ready account. Worker
  `a608dfb8-7ef8-420c-b5d9-d8813bef3b1a` published; delivery/CI details in handover.
  All 13 HTTP/asset checks pass. Source `941d691` pushed; [Draft PR #1](https://github.com/MTFOODA/PharmaSuite/pull/1)
  is open for review; no automatic merge. Source CI is tracked in handover.
  Earlier dated biometric-lock/3D notes below are historical and superseded.

## Session/biometric and desktop follow-up — 2026-12-22 (latest)

- Replaced conflicting Android biometric-token storage with fresh local_auth
  checks around the existing securely persisted SDK session. Cancellation keeps
  routes locked; saved-session UI, explicit password fallback and logout are clear.
- Native sign-in/staff switching awaits storage completion. Compatible secure
  storage options prevent algorithm alternation; no automatic data-reset option.
  Restoration timeouts offer retry; Google initiation preserves existing sessions.
- Windows custom callback registered per user and routed to the existing engine.
  Harmless-link forwarding passes. Actual Windows account state was ready before
  and after close/reopen without another login; app remains open and responding.
- Customer/workspace header stays horizontal/full width; language uses translation
  glyph. 320/390/1440 Arabic/English tests exercise both light/dark themes.
- Analysis clean; 189 Flutter tests pass / three opt-in live skips; six Edge tests
  pass. Web release, Android debug, Windows debug build; phone updated in place,
  opened with no unhandled startup errors. Hardware biometrics/mobile relaunch,
  Google consent and visual acceptance await owner confirmation; iOS needs macOS.
- Worker `9a1c01b3-26c6-4c24-9d0d-c5e60fc2e522` published; 16 hosted byte/HTTP checks
  pass. No database/Auth configuration change or account reset. Preserve user
  .metadata/devtools_options.yaml. Git/CI delivery recorded in handover below.

## Plain main.dart startup across platforms — 2026-12-22 (latest)

- Owner screenshot confirmed the missing-runtime-config screen after direct Run.
  Actual IDE run process had no dart defines; native log had no Dart exception.
  Shared main now loads the existing public JSON as an asset by default instead
  of selecting an unconfigured catalog shell. No-argument startup uses real Auth.
- Complete explicit override pairs still work; malformed/partial/private-key
  configurations are rejected. No credential, Auth/RLS or database change.
- Added device-neutral Debug/Profile launch files for both workspace roots;
  narrowed .gitignore exceptions to those files. Preserve existing .metadata,
  devtools_options.yaml and ignored editor settings.
- Analysis clean; 177 tests pass / three opt-in live skips. Actual default main
  smoke test expects account login; explicit preview-mode test also passes.
- Web release built without defines; Windows and physical Android ran main
  without defines and logged successful Supabase initialization. Phone updated
  without data clearing. Native error log clear. iOS build/runtime needs macOS.
- Edge Web also initialized Supabase from plain main; editor main-file templates
  use port8080 matching existing local CORS without changing hosted permissions.
  Existing Worker published as `18057bc2-98f9-4f63-8ff4-9045877f09a7`; 16 HTTP/
  asset checks pass, including the public config. First immediate post-deploy
  request returned the old bundle during propagation; repeat matched all files.
  Source `2e5316a` pushed normally; [remote CI](https://github.com/MTFOODA/PharmaSuite/actions/runs/51104230195)
  **passed**, including tests, release Web and SQL sync. Main-only editor
  templates/port8080 validated; installed/published app code unchanged afterward.

## Google icon transparency follow-up — 2026-12-22

- Removed the extra white ColoredBox/padding from shared PharmaIcon.google.
  Both sign-in and linking now show the existing transparent original G directly
  on their button surface in light/dark modes; artwork and Auth behavior unchanged.
- Analysis clean; existing Google-button widget check passes in both themes.
  Web release/Android debug/Windows debug builds pass; Worker version
  `f611654d-fb40-41a5-a88b-53cfedc66543` published, 15 HTTP/asset checks pass.
  Windows reopened/responding; Android APK ready but phone disconnected, so this
  APK has not been installed. Source `0e7adf3` pushed; [CI](https://github.com/MTFOODA/PharmaSuite/actions/runs/50982788723)
  is still running. Prior full-suite/CI counts below are historical
  checks for the preceding account milestone, not new checks for this small edit.

## Persistent sessions, staff switching and corrected icons — 2026-12-22 (latest)

- Theme controls now show the upcoming sun/moon action; Google login/linking uses
  the official colored G instead of the user icon. Brand emblem preserved.
- Supabase sessions persist on native platforms in OS secure storage; Web keeps
  existing SDK storage. Refresh/logout, server revocation and optional biometric
  locking are preserved. No plaintext password or per-staff token cache.
- Top-bar Switch user opens the active same-pharmacy team list and verifies the
  selected employee's password. Wrong credentials preserve the current session;
  success loads real permissions, clears old biometric enrollment and recreates
  account pages/Cubits. Other devices remain signed in.
- Fifteenth additive function-only migration applied; account-login deployed via
  API. Hosted rollback authorization/audit test and three anonymous-denial live
  checks pass; postflight has no new RLS/grant/fixture issue. Existing accounts,
  passwords, demo inventory and database tables preserved.
- Analysis clean; 173 Flutter tests pass / three opt-in live skips, plus six Edge
  handler tests. Web release/Android debug/Windows debug builds pass. Phone APK
  updated in place and app foregrounded; new native Windows process opened.
- Final Worker version `2da7aacc-1a13-48b4-b34e-fe820bddc922` published with vars
  preserved; 15 HTTP/asset byte checks pass. No paid resource/DNS change.
- Source milestone `b9d2478` pushed normally; [remote CI](https://github.com/MTFOODA/PharmaSuite/actions/runs/50981206960)
  **passed**, including six Edge tests, release Web and SQL sync. Final review's
  22 account/SDK tests and analysis pass; final
  Web/Android/Windows artifacts match the source milestone. Native startup logs clear; signed-in hardware
  persistence/switching and biometric acceptance remain manual checks.
  See [behavior/security](SHARED_DEVICE_ACCOUNTS.md) and
  [labelled widget captures](visual-verification/accounts-2026-12-22/README.md).


## Compact mobile dashboard and complete record lists — 2026-12-22 (latest)

- Live dashboard: two metric cards per row on phone/mobile web, compact spacing,
  readable amounts; four columns retained for wide content. Alert/order previews
  capped at three, with See more navigation to complete authenticated pages.
- New server-paged bilingual order/alert search, filters, totals and load-more;
  shared receipt cards preserve immutable price history. Cubit ignores stale
  requests. Existing accounts, permissions and training/commercial distinction kept.
- Shared `PharmaIcon` adopted across application-owned UI, with 31 offline CC0
  3dicons assets (2.38MB), dimensional precision controls and high-contrast fallback.
  Source/license/provenance: [icon design](PHARMA_3D_ICONS.md).
- Additive list RPC migration applied; 14 migrations synchronized. Hosted
  65-order/65-alert rollback test passes, including final page and tenant denial.
  Postflight: no missing RLS, exposed definer bodies, anonymous list grants or
  leftover fixture products. No scenario/Auth reset.
- Analysis clean; final full suite **159 passed / three opt-in live skips**;
  focused capture suite 23 passed. Web release, Android debug and Windows debug
  builds pass. Phone updated with install -r and opened; responsive native Windows
  window opened. App startup error logs clear; accounts/data preserved.
- Existing Worker published as `3ff598c6-df14-4ada-a653-58a01d999a8e`;
  12 HTTP/asset byte checks pass. No DNS, infrastructure or paid changes.
  [Layout evidence and acceptance limits](visual-verification/compact-2026-12-21/README.md).
- Source milestone `8d27038` pushed normally to `development/supabase-runtime`;
  [remote CI](https://github.com/MTFOODA/PharmaSuite/actions/runs/50976948973)
  **passed**, including Web build and SQL artifact sync. Live Data API rejects
  anonymous list RPC with HTTP401/code42501. Follow-up commit records evidence only.

| Current task | Status | Acceptance boundary |
| --- | --- | --- |
| Phone/mobile-web two-column metrics | Implemented/tested | Native startup verified; manual authenticated visual acceptance pending |
| Three-item alerts/orders with See more | Implemented/tested | Complete tenant-scoped server search/filter/paging verified |
| Shared 3D icons for existing/future UI | Implemented/tested | CC0 assets plus dimensional precision glyphs; high-contrast exception |
| Platform builds and existing Worker | Built/published | Web/Android/Windows pass; iOS needs macOS |
| All-screen direct visual/motion parity | Pending | Capture hosts unavailable; widget images are not paired live comparisons |


## Native installation and launch — 2026-12-21 (latest)

- Android debug APK built, updated in place on the physical Android17/ARM64
  device and opened. Fresh startup error log clear after Android-specific
  Impeller-safe motion composition (translation retained, alpha inheritance removed).
- Windows x64 native debug build passed after owner-approved C++/CMake/ATL setup,
  local build junctions and a target-scoped local_auth/MSVC14.52 compatibility shim.
  PharmaSuite is open in a responsive titled window with no startup errors.
- Analysis clean; 136 tests pass / three opt-in live skips. Both artifacts use
  the existing public runtime configuration. No app data cleared or account reset.
- Native launch evidence/hashes/limits: [device report](visual-verification/native-2026-12-21/README.md).
  Manual phone interactions and live desktop visual acceptance remain pending;
  screenshots contain unrelated overlay or the capture host is unavailable.

## Pharmacy runtime and development scenarios — 2026-12-21 (current)

Continued from `0590cda`; no reset or prior-work replacement. Added live dashboard,
sales chart, orders/immutable receipts, alerts, reports, POS, owner settings and
stock-transfer UI using the existing glass system. Authenticated routes/sidebar
now connect them to protected RPCs rather than preview fixtures. Shelves load
all paginated balances and sort trade names/Arabic-only names; inventory handles
Data API failures, SKU/demo badges and sale-ineligible batches correctly.
Three additive migrations applied after inspection/dry-runs; existing ten preserved.

Located Hussam El-Dine and `hussam`; no password reset. Prepared an idempotent
database seed for 100 bilingual pharmaceutical candidates plus 30 synthetic
care/supply products per pharmacy, independent sales-floor/warehouse lots,
alphabetical storage, three fictional suppliers, purchases and demo sales.
Hosted rollback validation passed: 130 products, 520 batches/balances, 260
positions and five demo orders; repeated seed did not duplicate them. Those
initial validation records were rolled back. After explicit owner approval with
a real email, the scenario was permanently populated in both pharmacies:
**130 products each (100 pharmaceutical candidates + 30 care/supply), 520
batches/balances, 260 occupied positions, two locations and three synthetic
suppliers each.** Initial receipts are maintenance imports audited to the platform
admin; they do not activate or bypass the new owner's password gate. Community
names remain unverified/draft, and a database constraint prohibits demo publication.

The earlier fake-email proposal was rejected before execution; the owner then
explicitly supplied a real mailbox. `elshaab` was provisioned through existing
Auth Admin/reserve/finish workflows with owner access to El-Shaab only. Username
login and actual Auth identity were verified; initial password change is still
required and blocks protected management RPCs. Its temporary password is DPAPI
encrypted locally and absent from source/logs. Existing `hussam` was preserved.
Hussam has six labelled training orders (five initial plus one concurrency test);
El-Shaab has none while its initial-password gate is active. No genuine sale or
payment is claimed. Re-running the approved seed did not duplicate records.

Hosted rollback tests passed FEFO/reservations, expiry/quarantine exclusion,
floor/warehouse separation, exact EGP totals, idempotency, stale-price and oversell
rejection, tenant isolation, transfers and immutable order/receipt snapshots.
**135 local tests pass / three opt-in live skips**, analysis is clean, final Web
release/Android debug builds pass. Two competing real database requests against
tagged DEMO stock produced one committed training sale and one stock rejection;
remaining stock and the ledger reconcile. New 24 responsive widget captures cover
dashboard/POS at three sizes, both languages/themes. Final deployment/CI evidence
follows at delivery. Existing security advisor warnings outside greencare
are documented, not changed. Live browser/native reference tools remain unavailable;
exact Figma/device animation parity remains pending. See
[scenario implementation and approval boundary](PHARMACY_DEMO_SCENARIOS.md).

Published Worker version `7e41ba3e-803c-410f-b606-0dff6449aa24` at the existing
PharmaSuite URL. Final format: 92 tracked Dart files unchanged; combined migration
artifact matches all 13 local/hosted entries. Implementation `51ac325` is pushed;
[remote CI 50840022732](https://github.com/MTFOODA/PharmaSuite/actions/runs/50840022732)
passed all steps. Nine hosted HTTP/asset checks match local release bytes.

## Approved pharmaceutical glass identity — 2026-12-20 (current)

The owner's two newly attached Light/Dark references supersede the preceding
charcoal/flat palette. Implemented a central ThemeExtension/ColorScheme and all
nine requested Pharma glass components. Both runtime and preview app roots use
the generated pharmaceutical artwork, mesh atmosphere and adaptive glass frame.
Shared cards/buttons/forms across existing presentation modules now consume the
system. Sidebar, headers, dialogs, skeletons, dense invoice surfaces, hover/press,
staggered entrances and official fade-through page transitions are integrated.
Preserved the prior uncommitted customer-view feature, logo refinement and every
existing data/business callback. No database/Auth/RLS/provider changes or runtime
fixture insertion. The new background art is decorative and excluded from semantics.

Researched current stable flutter_animate 4.5.2, Rive 0.14.11, Lottie 3.8.2 and
Flutter-maintained animations 3.0.0 using current pub.dev API metadata. Selected
only **animations 3.0.0**, compatible with installed Flutter 3.47.7. Other movement
uses SDK widgets. Glass blur is grouped/clipped, reduced on mobile and skipped
when nested or high contrast; card opacity does not wrap filters. Background
movement is finite and theme images are prefetched with bounded decode sizes.

Validation: clean analysis; **101 local tests pass**, three opt-in live tests
skipped. All 17 existing preview screens are checked in both themes. Saved 34
before and 34 after desktop widget renders, plus 12 before/after responsive
customer variants. Captures wait for actual image decoding; earlier flat-looking
captures without decoded artwork were replaced. Checked contrast, nested blur,
reduced motion, viewport/overlay behavior and existing workflows. Fixed real
mobile bottom-sheet clipping by supplying the inner viewport and keeping mobile
full bleed. Final release Web and Android debug builds passed after the
background-prefetch refinement. Published Worker version
`e50e1995-dfba-4b3b-85c0-9258477213cf` at
https://pharmasuite.mtfooda.workers.dev.
Hosted checks: nine HTTP/asset checks pass, including exact local/release bytes
for both new background assets. CI-format check: 82 Dart files, zero changes.
Implementation commit `d6419fb` is pushed. Remote
[CI run 50678876533](https://github.com/MTFOODA/PharmaSuite/actions/runs/50678876533)
passed every step, including tests, Web build and SQL synchronization.
Windows build was attempted and stopped at the host's plugin symlink/Developer Mode
requirement. iOS requires macOS. No host security/system setting was changed.

See [design system and library evaluation](PHARMA_GLASS_DESIGN.md) and
[comparison evidence](visual-verification/glass-2026-12-20/README.md). Direct
browser/native capture is still unavailable; widget renders are not live browser
screenshots. Hardware smoothness, live animations and exact reference parity
remain separately pending. Earlier incomplete commerce/catalog workflows remain
incomplete; this batch does not fabricate chart values or complete them by styling.

## Customer view and visual refinement — 2026-12-20

Owner requested administrator access to the customer experience plus improved
dark colors, motion and logo clarity. Added a workspace entry to `/shop` and
an explicit return control. It keeps the authenticated identity/admin role;
no impersonation, artificial membership, anonymous access or RLS changes.
The shop uses the existing `browse_storefront_products` safe RPC, not private
product-table reads or demo products. Pharmacy choice respects existing RLS.
Includes bilingual search, paginated results, product details, genuine EGP offer
labels and visit-only favorites. Checkout/order submission is still incomplete;
this page creates no fictional order/payment. A pharmacy with no reviewed,
published products correctly displays an empty shop. General public pharmacy
discovery and persistent customer favorites remain separate unfinished workflows.

Shared dark theme now uses charcoal surfaces, layered neutral inputs/cards,
readable secondary text and emerald action accents. Updated account-security
header. Shared motion uses 140/240/280ms easeOutQuart timing, smaller route slides
and a 2px interactive-card hover lift, honoring reduced-motion settings. These
are explicit visual refinements, not measured latest-Figma animation timings.
Generated/refined a second transparent 3D emblem with broader cleaner forms and
tighter padding, kept the original, added density-aware decoding and regenerated
native/PWA icons. See `PHARMASUITE_BRAND.md` for the asset and exact prompt.

Validation so far: clean analysis; full suite **94 local tests pass**, three
opt-in live tests skipped; 24 final focused checks cover admin/return identity,
initial-password gating, safe RPC shape, stale-response rejection, pagination,
text contrast and 12 viewport/language/theme variants. Saved 12 labelled widget
renders under `visual-verification/2026-12-20/`, using fictional test products
only. Reviewed desktop dark and Arabic mobile dark renders. Browser host and
native pipe remain unavailable, so live browser/Figma/device acceptance is
pending. Web/Android builds and deployment evidence are recorded at delivery.
No new SQL migration, hosted mutation or admin password operation in this batch.

## PharmaSuite accounts, live operations and branding — 2026-12-20

This owner-authorized batch supersedes earlier authentication deferral. Kept the
existing branch/history and renamed origin to `MTFOODA/PharmaSuite`; internal
package/schema identifiers remain compatible. Added the generated transparent
emerald 3D emblem, shared wordmark and Android/iOS/Web/Windows app icons.

Applied exactly three additive migrations after hosted inspection, rollback-only
schema/grant validation and CLI dry-run: `20261219185648`, `20261219190105`,
`20261220052253`. The hosted history matches all ten local migrations. There are
**43 application tables, all with RLS**, and zero exposed security-definer bodies.
Added accounts/provisioning/audit/throttling and operational tables for inventory,
purchasing, storage, customers/carts/orders/receipts and related records. Table
existence does not complete checkout/POS, payments, reports or their workflows.
The combined SQL artifact is synchronized with the ten migrations.

Deployed `account-login` and `account-admin` Edge Functions. They validate real
Auth identities, derive the actor server-side, enforce admin/owner scope and keep
service credentials on the server. Provisioned the requested `fooda` identity via
Auth Admin, with the owner's chosen password held in process memory only and a
mandatory first-password change. Public signup is disabled; email confirmations
are off and Admin-created accounts are confirmed without sending a message.
Existing Google provider credentials/nonce checks were preserved, manual identity
linking enabled and the PharmaSuite Web/mobile callback allowlist configured.

Flutter now opens real account login and protected routing, account security,
platform pharmacy/owner provisioning and owner staff provisioning. Management is
blocked on both client and server until the initial password changes. Added old
password verification, Google linking/login and an Android-only biometric-gated
refresh-token vault. No account password is stored on the device. Native biometric
hardware, Google consent and all supported platform acceptance remain separate.
Live inventory/supplier/receiving/storage repositories replace historical HTTP
adapters in the authenticated runtime. Receiving is exact EGP, atomic and request
idempotent; immutable ledger entries record the actor. Storage saves names and
hierarchy, but assignment/transfers are incomplete. Shelves explicitly warns when
its first 100 loaded stock records limit the location search.

Hosted checks passed: 13 Auth/login/initial-gate/negative-role checks; isolated
positive hierarchy/receiving/idempotency/tenant/role/provisioning SQL checks. The
latter rolled back all application fixtures and removed only its three tagged
Auth identities. Postflight confirmed zero remaining test pharmacies/identities.
No email, paid branch, schema reset, unrelated-record deletion or auth.users SQL
write. Advisors still flag pre-existing `public.rls_auto_enable` access and the
disabled paid leaked-password feature; unrelated public objects were not changed.
Service-only deny-by-default tables intentionally have no client policies/grants.

Validation: clean Flutter analysis; **77 local tests pass**, three opt-in live
tests skipped. Release Web build and Wrangler dry-run pass. Fixed the longer
brand's narrow-layout overflow, warehouse's legacy starting route, single-item
NavigationBar assertion and SDK-isolate widget-test teardown hang. Android build
and Cloudflare publication evidence are being collected below. A transient
automatic approval-review usage limit prevented one earlier test invocation;
it was retried only after the stated retry time and then ran successfully.

Direct visual verification was attempted again on 2026-12-20: browser access host
unavailable and Windows native pipe missing (os error 2). No paired Figma/Flutter
screenshots or motion recordings were possible; all-screen visual parity remains
pending. Verified Egyptian catalog coverage is unchanged: 1,000 community medicine
candidates remain unverified. Live checkout/POS/stock allocation, cart repricing,
receipts/reporting and pharmacist verification transitions still need work.

See [deployment/setup](PHARMASUITE_DEPLOYMENT.md), [brand asset](PHARMASUITE_BRAND.md)
and the handover for final release evidence. Do not rerun the admin bootstrap:
it deliberately resets the requested account's password/initial-change gate.

### Release evidence

Final code/config checkpoint `8083616` is pushed. Its remote
[CI run 50645351819](https://github.com/MTFOODA/PharmaSuite/actions/runs/50645351819)
passed all checks. Both runtime and native-configuration milestone CI runs are
successful. Final documentation recording this result changes no app/SQL code.

Code milestone `fadf64d` is pushed to the existing development branch. PR creation
again returned integration 403; the updated draft and compare link are saved.
Remote [CI run 50644780265](https://github.com/MTFOODA/PharmaSuite/actions/runs/50644780265)
passed formatting, analysis, tests, release Web and SQL verification. Native
follow-up fixes AppCompat themes and
callback ownership; its final Android debug rebuild passes. Google initiation
returns the expected provider/callback, but consent remains unverified. Thirteen
hosted account checks were rerun successfully after deployment.

2026-12-20 checkpoint checklist (historical):

| Task | Status | Evidence / remaining acceptance |
| --- | --- | --- |
| BRAND-001 PharmaSuite rename/logo/icons | Implemented | Shared app brand and native/PWA assets; hardware appearance pending |
| AUTH-001 account/role provisioning | Implemented, partial acceptance | Hosted login/SQL role checks pass; Google consent and successful password-change acceptance pending |
| OPS-001 live operational schema | Applied | 43 RLS tables, ten migrations; receiving/storage tested; other transaction workflows incomplete |
| WEB-001 existing Worker release | Published | Version/HTTP evidence below; dashboard Git build configuration pending |
| UI-REBUILD-001 all-screen design/motion | In progress | Direct visual tools unavailable; no Figma parity claim |
| CATALOG-VERIFY-001 verified Egyptian coverage | In progress | 1,000 community candidates remain unverified |

- Published existing Worker `pharmasuite`, version
  `f2e5199d-29fe-43c1-9ff5-2b80b07b98ff`, to
  https://pharmasuite.mtfooda.workers.dev. Wrangler exit 0; no DNS or purchases.
- Seven deployed HTTP/asset checks pass, including matching SHA-256 bytes for
  HTML, JS, bootstrap, PWA manifest, brand emblem and mobile-sized icon, plus
  `/auth/callback` SPA fallback. This verifies delivery, not browser rendering.
- Android debug APK with real runtime configuration built successfully:
  `frontend/greencare/build/app/outputs/flutter-apk/app-debug.apk`.
  No release signing, hardware biometric or Google consent acceptance is claimed.
- Repaired the icon generator's unintended Xcode boolean-setting substitution;
  original Swift-asset setting is preserved. iOS still requires a macOS build.
- Cloudflare Git build commands/lockfile are prepared; dashboard Git integration
  settings were not changed. Manual deployment success does not prove that its
  formerly failing continuous build has been repaired.

## Smart Shelves and shared motion — 2026-12-19

Code checkpoint `eda84d0` is pushed to `development/supabase-runtime`, preserving
`cb56571` and earlier commits. Added explicit preview pharmacy/warehouse →
cabinet → shelf → drawer hierarchy, localized names, classification search,
product-location reveal, breadcrumbs, expandable drawers/cabinets, highlighted
product selection and add/rename/classify dialogs. Codes/IDs/parents cannot
change during rename; duplicate codes and invalid/cross-location parents are
rejected. This is a separately injected **local preview** layout repository,
not live storage configuration, assignment or inventory movement.

Centralized provisional motion for route fades/directional slides, eight
presentation modules' dialogs, theme changes, customer section tabs, drawer
expansion/selection, hover/focus and a collapsible shared management sidebar.
Sidebar state persists across navigation. Custom motion honors reduced-motion
and accessible-navigation settings; no perpetual pulse/timer. Actual Figma
duration/easing/scroll/hover fidelity remains unverified.

Direct Figma/browser and Windows capture tools were attempted and unavailable;
web retrieval also failed. See `visual-verification/README.md` for exact errors,
the required viewport matrix and all 17 per-screen acceptance rows. Saved 12
Flutter widget-test renders with bundled fonts, explicitly **not** live paired
Figma comparisons or visual acceptance. No screen is marked visually complete.

Full regression: clean analysis and 70 local tests passed, three live skips.
Final analysis and all 16 focused tests passed after the last selection/font
refinement. Saved all 12 renders with text and icon fonts; debug Web and Android
builds passed. Windows build was attempted with the installed Visual Studio 18
C++ toolchain but stopped at Flutter's plugin symlink/Developer Mode requirement.
No system settings changed. iOS cannot be built on this Windows host. Tests exposed
and fixed collapsed-sidebar avatar constraints and a zero-duration AnimatedSize
layout mutation; reduced-motion expansion now omits the animated render object.
Prior `cb56571` CI failed only formatting in two comment-added files; those were
formatted. Remote [CI run 50522323994](https://github.com/MTFOODA/Pharmacy-Suite/actions/runs/50522323994)
for `eda84d0` **passed**, including exact format, analysis, tests, release Web build
and SQL artifact verification. PR creation was attempted
but GitHub integration returned 403 (`Resource not accessible by integration`);
no PR was created and no repository protection was bypassed. A reviewable draft
is saved in `PULL_REQUEST_DRAFT.md`; the documentation-only follow-up does not
change the verified Dart/SQL code.

## Pricing workbench milestone — 2026-12-19

Previous `ba35960`/`39641f2` milestone is preserved; remote CI for `39641f2`
is verified successful (run `50422716697`). Added the prices/offers workbench
using existing tenant/product-scoped RLS reads and protected mutation RPCs,
with a separately injected temporary preview repository. No migration or
infrastructure recreation; no hosted writes in this batch.
The earlier CLI read/new-migration command was not executed because automatic
approval review hit a usage limit; no alternative hosted write was attempted.
Implemented bilingual responsive evidence/package panels, exact regular-price
editing, fixed/percentage/promotional discounts, optional Cairo schedules,
offer editing/cancellation and actor/timestamp price history. Regulatory-review
gates remain enforced; applying a fixed reviewed official price uses the existing
RPC. HTTP adapter tests verify schema/filter scoping, exact decimal payloads,
source-claim separation and UTC parsing. Live authorized mutation tests remain
pending, not replaced by mocks or preview acceptance.

Preview workbench changes persist across management navigation until preview
exit; immediate sample offers render crossed-out originals. Scheduled preview
dates stay wall-clock strings and are not advertised as active offers. Customer
and management offer state is not yet shared. Added verification-state badges
and management filters for unverified/pending/verified/rejected; this does not
implement or authorize pharmacist verification transitions.

Checks: localization generation, formatting, clean analysis and **54 local tests
passed**, three opt-in live tests skipped. SQL artifact matches all seven existing
migrations. Android debug preview build passed after regenerating the latest
localizations (the first Android attempt failed on missing generated getters).
Web debug preview final rebuild also passed. Windows/iOS were not rerun. Visual parity remains
pending; all 17-screen checklist rows remain partial. Verified catalog coverage
is unchanged: 1,000 community candidates are unverified, not EDA records.

## Active batch — 2026-12-19

Inherited UI-REBUILD-001 is partial; preserving six uncommitted reconstruction
files on `development/supabase-runtime` at `01ba9d2`. Reproduced the failed step:
formatting and analysis pass; three widget tests failed due to a customer
sidebar logo overflow and a supplier test tapping an offscreen button. Fixed
the bounded logo and made that test reveal the scrolled action before tapping.
Continuing shared typography/responsive reconstruction and exact EGP pricing.
Browser/native UI hosts are unavailable and the Figma URL is not retrievable
through web tools; use the direct measured audit without claiming new parity.

### Verified implementation batch

Git code checkpoint: `ba35960`, pushed to the existing development branch.
Remote CI run `50422652519` is in progress; local checks below are completed.

- Preserved the six inherited visual edits and bundled the audited Manrope,
  DM Sans and Noto Sans Arabic fonts with licenses. Shared typography applies
  across all 17 reachable preview destinations. Screen parity remains Partial.
- Runtime medicine-candidate search now uses the documented eg-drugs public
  API, with Unicode queries, pagination, request coalescing, bounded caching and
  conservative throttling. Source attribution and unverified status are explicit.
  A new test exposed/fixed a future self-dependency in request cleanup.
- Synchronized 1,000 attributed candidates into Supabase at upstream revision
  `64660b26950a13289d43107a42e4b075bbb73be5`. Claims stay separate from verified
  ingredients, origin, regulatory eligibility and official/pharmacy prices.
- Applied four additive migrations: pricing reviews/offers/audit/idempotency,
  safe server quote, community provenance, private RPC implementations. Seven
  migrations total, all 15 application tables have RLS, no exposed definer body.
  Catalog and pricing rolled-back SQL checks passed; fixture absence verified.
  Advisors now report only the pre-existing out-of-scope public helper grants.
- Shared exact-EGP model/price label, preview offer editor, expiry/rounding and
  immutable sample price snapshots implemented. Live mutations use locked,
  tenant/role-checked RPCs with regulatory review gates, Cairo schedules and
  append-only audit. Genuine authorized mutation/concurrency tests remain unrun.
- Most recent completed checks: analysis clean, 45 local tests passed and three
  separately executed live catalog checks passed. Debug preview Web and Android
  builds passed. Final management-only offer integration passed analysis and
  the 45-test suite (three live tests skipped there, run separately above).
  Windows/iOS not re-run.
- Incomplete: fresh visual comparison, exact 17-screen parity/secondary flows,
  trusted regulatory/clinical data, full live staff pricing UI, cross-experience
  offer state, real cart/POS/checkout/immutable order-line integration and all
  authorized workflow tests. See `PRICING_ARCHITECTURE.md` for concrete limits.

## UI reconstruction priority — 2026-12-19

**Preview expansion, base `39b05a6`:** Reports now has a fictional chart and
period selector; Staff has temporary example members; Settings has local form
and preference controls. Customer Shop separates fictional demo items from the
public reference catalog; Cart, checkout, My Orders and Profile have local-only
preview interfaces. Checkout sends no order or payment and reserves no stock.
Preview state is discarded on exit; customer state is also discarded when
switching experiences. No database or authorization changes were made.

Localization generation, analysis, 41 tests and a debug Web build passed; two
live tests skipped without public runtime defines. Tests cover all destination
navigation, checkout validation/totals/reset and example staff reset. A running
desktop Web preview showed a demo cart; a requested mobile screenshot clipped.
The catalog was unconfigured in that build. Full Figma parity, many interactions,
and authenticated workflows remain incomplete; see the screen checklist.

**Bulk preview, base `f71587a`:** all 17 primary navigation destinations now
open in debug preview. Added inventory-backed shelf and alert views, report,
staff and settings panels, and a customer shell with public reference search,
category filters, product details and temporary favorites. Cart, customer
orders and profile show explicit access limitations; they are not completed
shopping workflows. Shelf/alert views cover only the first 100 fictional rows;
they are not production stock alerts. No authenticated operations, payment,
checkout, staff permissions or clinical approvals were added.

Localization generation, analysis, 39 local tests and a debug Web build passed;
two live tests skipped. Widget tests exercised navigation to all 17 destinations
and narrow Arabic customer navigation. Design parity, complete dialogs, mobile
visual review and production functionality remain incomplete. See the checklist
in `FIGMA_DESIGN_AUDIT.md`; this is not acceptance of all screens. A debug Web
browser showed desktop shelves and an unconfigured customer Shop. The
390-pixel capture was clipped and does not establish mobile visual parity.

**Latest progress, base `6a5a0a0`:** management preview now includes POS and
Orders routes and the five-item mobile navigation. POS searches fictional
inventory and maintains a quantity-limited local basket across navigation;
orders provide anonymous examples, status filters and a detail dialog.
Exiting preview discards the basket. No sales, payments, reservations, order
processing or clinical approvals are performed. The dashboard links to these
screens but is still incomplete. The customer preview remains public catalog
only. See the 17-screen status checklist in `FIGMA_DESIGN_AUDIT.md`.

Localization generation, analysis and 36 local tests passed; two opt-in live
tests were skipped. Desktop browser inspection showed both new screens and
revealed a column-width issue subsequently fixed and covered by a widget test.
The corrected final layout and mobile visual parity have not been compared
against the reference in a running browser. No platform builds or database
changes were performed.

**Task `UI-REBUILD-001`: IN_PROGRESS.** Following the owner's instruction to
stop exhaustive auditing, initial presentation reconstruction adds shared
theme tokens, a responsive management shell, preview theme/language/experience
switching and a dashboard. Dashboard inventory counts only the first 100
fictional inventory rows; sales, alerts and orders are explicitly unavailable.
The customer experience remains the public reference catalog, not a shop.
No database, identity or business-transaction behavior was added.

Localization generation and Flutter analysis passed. The full local suite
passed 34 tests with two opt-in live tests skipped. A running debug web preview
was inspected at desktop and a requested 390-pixel viewport; mobile screenshots
were clipped by the browser capture, so responsive visual parity is not
established. The dashboard lacks the reference illustration and functional
charts, and the shell omits unfinished navigation destinations. Fonts and other
screens remain unverified against the reference. Continue in the owner's
specified order without claiming visual completion. See `FIGMA_DESIGN_AUDIT.md`
and `AGENT_HANDOVER.md`. Base commit: `3c1bed9`.

## Preview checkpoint — 2026-12-19

**Task `SB01-DEMO-001`: COMPLETED for the existing screens only.** An explicit
debug-only build flag opens management and customer entry choices. Management
uses isolated, temporary fictional repositories for suppliers, local catalog,
categories and read-only inventory. The customer choice opens the existing
live public reference catalog, not a store. Purchase receiving is disabled;
there are no simulated financial transactions, hosted writes or identity
changes. Preview banners and exit controls are accessible and localized.

Verified formatter, localization generation, Flutter analysis, 33 local tests
(two opt-in live tests skipped), and a flag-enabled entry-point test. Browser
verification exercised management, exit, customer entry and attributed live
catalog results with public configuration. A release Web build with the flag
enabled showed the normal configuration page rather than demo; the existing
CupertinoIcons warning remains. No Android/iOS/Windows builds were run here.
See README for the run command.

**Remaining:** most requested management and customer screens, real protected
repositories and transactions, verified Egyptian medicine providers and
production authorization remain incomplete. Next: implement the next real
protected inventory slice and its secure transactional backend, alongside
additional previewable screens without representing fixtures as live data.
Base commit: `697da38`; checkpoint commit will include this entry.

## Prioritized remaining work — 2026-12-19

The normal runtime exposes only public reference catalog browsing. An opt-in
debug preview now exposes fictional inventory, supplier and local-catalog
screens; none is connected to an authorized runtime workspace.
Checklist items are incomplete unless a full database/API, UI, integration
and test path is verified; historical backend or fake-widget tests do not
establish runtime parity.

1. **Pharmacy inventory and operations**
   - [ ] Authorized workspace and membership, inventory locations and balances.
   - [ ] Warehouse/pharmacy filtering, shelf/drawer management and assignment.
   - [ ] Batch receiving, expiry, stock transfer, movement history and alerts.
   - [ ] Camera/external barcode scanning and product lookup.
   - [ ] Dashboard, POS, sales, receipts/returns, orders and delivery.
   - [ ] Suppliers, purchases, reports, staff, notifications and settings.
2. **Catalog**
   - [ ] Authorized Egyptian medicine and distributor feeds; broaden licensed
     personal-care, nutritional and medical-supply sources.
   - [ ] Unified attributed search, barcode, categories, duplicates, images,
     pagination, manual products and owner-defined categories.
   - [ ] Authorized selection, inventory receipt and verified publishing;
     do not publish unverified medicine.
3. **Customer**
   - [ ] Storefront, categories, search, product details and favorites.
   - [ ] Cart, server-validated checkout, payment interfaces, addresses,
     delivery coverage, orders and tracking.
   - [ ] Customer profile, settings and notifications.
4. **Quality and release**
   - [ ] Approved Figma parity, accessibility, English/Arabic, RTL/LTR,
     light/dark and responsive behavior on all four target platforms.
   - [ ] Authorized end-to-end/concurrency checks, provider permissions,
     Windows build with symlink support, iOS build on macOS and CI results.
   - [ ] Final authentication and approved payments, deferred as requested.

**Task `SB02-UI-001`: COMPLETED for the injected UI only.** Changed inventory
loading to hide old stock whenever search/location filters change, including
on failure; added immediate keyboard-scanner submit and localized clear-search.
Formatter, Flutter analysis, and 26 tests passed; two opt-in live tests were
skipped. Tests use fictional repositories. No database or identity changes;
the management runtime remains unavailable. Physical scanners and cameras
have not been tested.

**Task `SB02-UI-002`: COMPLETED for the injected UI only.** Warehouse/pharmacy
chips require an explicit matching location before stock is displayed, rather
than presenting all-location stock as type-filtered. Analysis and 27 local
tests passed, including a focused widget test; two live tests were skipped.
This does not implement aggregate multi-location type filtering, a live
management workspace or real integration testing.

## Current owner decision and active task — 2026-12-18

### SB01-T005 — Catalog retry and platform verification

Status: **COMPLETED** for this focused fix. A failed next/previous page or
new search can now be retried at the failed offset rather than silently
refreshing the previously displayed page. Existing results remain visible
until the requested page succeeds. The cubit, catalog page and focused
unit/widget tests were updated; no database objects or records were changed.

Verification: Flutter formatter and analyzer passed; **23 local tests passed**
with two opt-in live tests skipped, and those two live SDK tests passed
separately. Android debug APK and configured Web builds passed; Web retained
the CupertinoIcons warning. Windows debug build is blocked by disabled host
plugin-symlink support; iOS was not run on this Windows host. Read-only hosted
metadata confirmed 3 tracked migrations, 11/11 tables with RLS and 39/39
unverified Open Beauty Facts records. Authorized owner-write verification
remains blocked pending explicit temporary Auth-user authorization.

Previous SB01-T001A offline UI task is completed; SB01-T001 SQL/runtime work
is partial. Continuing it now against the existing development project with
additive migrations and isolated, rolled-back test records. Paid branches are
prohibited. This supersedes older branch gates below. Real Auth UI stays
deferred; no authorization bypass is allowed. Preserve commits and publish a
dedicated development branch/PR as explicitly requested by the owner.

### Current verified results

- SB01-T001 catalog SQL foundation: applied through official CLI migration
  tracking. Three migrations exist; all 11 application tables have RLS.
- SB01-T002 scoped development verification: non-destructive SQL checks pass
  for grants/RLS, public non-medicine browse, invalid bounds, tenant denial,
  publication and negative-price guards. All exact fixture IDs are absent after
  rollback. No schema reset, downgrade, Auth or unrelated-record mutation.
- SB01-T003 runtime: SDK initialized from public build defines; Supabase-only
  DI and `/catalog` are live. Legacy session issuance is no longer registered.
  Protected management success paths remain unverified: Auth has zero users,
  and permission for a temporary identity is pending under
  `DEVELOPMENT_IDENTITY_TEST_PLAN.md`. Login/OAuth UI stays deferred.
- SB01-T004 open catalog integration: **39 real named Egypt-tagged Open Beauty
  Facts records** imported from one bounded API page, with source/license
  attribution. Missing-name/non-Egypt rows skipped; all records unverified,
  no photos/stock/prices/medicine registration inferred. OFF request was
  access-restricted, no food import or bypass. No licensed medicine feed yet.
- Checks: formatter on tracked Dart, analysis, **21 local tests passed**;
  default suite skips two opt-in live tests, which were run separately with
  public defines and **both passed**. Web build with real public configuration
  passed (existing CupertinoIcons warning). Android build is in progress.
  Generated SQL synchronization passes. Hosted security advisors reported only
  the pre-existing out-of-scope `public.rls_auto_enable()` grants; no changes to
  that unrelated function were made.
- Replaced obsolete backend CI with pinned Flutter 3.47.7 setup, analysis,
  tests, web build and SQL-artifact verification. GitHub execution is pending.
- Preserved commits pushed to `development/supabase-runtime`; new runtime
  milestone and PR publication follow the checks. No push to main or force push.

## Active takeover checkpoint — 2026-12-18

Previous task SB01-T001 was partially complete. SB01-T002/T003 remain blocked
on isolated Supabase validation and real test identities. Official CLI login,
project link and management read-only SQL are now verified; no direct psql
retry was needed. Both application schemas and migration history are absent;
there are no preview branches. See `SUPABASE_INSPECTION.md`.

`SB01-T001A` is COMPLETED for its offline acceptance criteria: a standalone,
localized global catalog page supports bilingual query, manual barcode/type
filters, bounded pagination, category/price/cost/minimum-stock configuration
and draft selection through a token-free repository contract. Race/closure,
failed-page preservation, repeated submit and Arabic 320px layout/price checks
pass. Files: `global_catalog_repository.dart`, `global_catalog_cubit.dart`,
`global_catalog_page.dart`, `global_catalog_test.dart`, repository and ARBs.
The page has no app route or DI wiring pending real Supabase identity context;
it is not a live provider integration or a completed catalog feature.

Checks: formatting, Flutter analysis, all **20 tests**, web build, generated SQL
sync/verify and diff whitespace checks passed. Web retains its known missing
CupertinoIcons-font warning. Android/Windows/iOS builds and live integration
were not run. The local, unapplied migration now qualifies category-policy
outer columns and rejects NULL page bounds; SQL execution/RLS verification is
still NEEDS_VERIFICATION. No hosted writes, Auth/Storage changes or backup
deletion occurred. Exact next task: obtain approval for a temporary isolated
branch and validate migration/RLS/RPC there before runtime wiring.

Git milestone `8d498e7` was committed locally. Automatic approval review
rejected `git push origin main` because direct default-branch publication and
the broad preserved checkpoint require explicit trusted user approval. No push
occurred; publishing is BLOCKED pending that approval.

## Owner-directed Supabase rebuild

The owner replaced the FastAPI/Docker architecture with Flutter + Supabase on
2026-12-18. Treat the older phase table below as a historical implementation
record, not the current delivery plan. Existing Python services are retained
temporarily as Git/worktree reference and are not the target architecture.
Current rebuild task: `SB01-T001` — audit and scaffold the Supabase-native
project; add the first isolated SQL migration and replace Flutter API wiring.
Hosted writes remain blocked pending schema inspection and isolated test
verification.

On the latest connection attempt, the corrected local URL was parsed and its
percent-encoded credentials decoded for `psql` with `sslmode=verify-full` and
the local CA. PostgreSQL authentication was rejected again after the owner
updated the connection file; no schema query or write succeeded. The host,
session pooler port and project-suffixed username match the expected format,
percent escapes are well formed and no placeholder was detected. The
connection file remains ignored and untracked.

Catalog refresh ignores stale responses and results arriving after closure.
The catalog product form now selects its allowed types from the active
repository: the existing HTTP API receives its supported product kinds, while
the not-yet-wired Supabase repository retains its broader set. Flutter
analysis and all 16 tests passed; the new compatibility test uses a fake
repository and is not a live API test.

Statuses: `NOT_STARTED`, `IN_PROGRESS`, `COMPLETED`, `BLOCKED`, `FAILED`,
`NEEDS_VERIFICATION`, `DEFERRED`. `DEFERRED` means intentionally paused by the
project owner and is not equivalent to completion. Do not mark a task complete
without its acceptance criteria and actual verification. Relevant commit is
the latest known at the time of the entry; use `git log` for current history.

| Phase | Task | Dependencies | Status | Acceptance criteria | Modified files / tests / commit / remaining issues |
| --- | --- | --- | --- | --- | --- |
| PH01 | PH01-T001 Environment and repository inspection | None | COMPLETED | Inspect checkout, remote and available toolchain. | Clone at `7bbe846`; Flutter doctor and Docker version run. Android and Windows toolchain components missing; see setup. |
| PH01 | PH01-T002 Documentation baseline | PH01-T001 | COMPLETED | Preserve both specifications and create project-specific continuity and design documents. | Required documentation present; both preserved specifications match their supplied SHA-256 hashes. Initial commit `7bbe846`; ongoing design details remain tracked separately. |
| PH01 | PH01-T003 Prototype audit | PH01-T001 | NEEDS_VERIFICATION | Inspect all screens, interactions, languages, themes and responsive states; document observations. | Desktop navigation, representative dialogs, EN/AR, light/dark and mobile inspected; remaining edge states listed in audit. |
| PH01 | PH01-T004 Flutter project scaffold | PH01-T002 | COMPLETED | Generate a four-platform Flutter project and verify its generated baseline without claiming application features. | `frontend/greencare`: English/Arabic setup status, RTL and system themes; analysis and 3 widget tests passed. Web, Android debug and unsigned Android release builds passed; Windows toolchain unavailable; iOS untested. |
| PH01 | PH01-T005 Flutter application foundation | PH01-T003, PH01-T004 | IN_PROGRESS | Feature-first BLoC/Cubit, GoRouter, GetIt, API client, responsive GreenCare shell, Arabic/English RTL and focused tests. | Added dependency registration, localized GoRouter app root, debug-only session selection, shared management navigation, supplier/purchase screens, and catalog/inventory screens backed by FastAPI repositories. `flutter analyze` reported no issues, all seven widget tests passed, and `flutter build web` succeeded with CupertinoIcons font-asset and Wasm dry-run warnings. Tests cover Arabic RTL at 320x480, supplier/category/custom-draft creation, purchase submission, inventory search/location filtering, and owner/cashier/warehouse controls. Widget tests inject fake repositories; a live API/database client workflow has not been run. Inventory feature checkpoint `44396b7` is pushed. |
| PH02 | PH02-T001 Local database and backend | PH01-T004 | COMPLETED | Docker Compose, private PostgreSQL, FastAPI foundation and health checks verified. | `backend/`, `docker-compose.yml`, `.env.example`: 4 tests passed; isolated Compose startup, database persistence, readiness failure and credential escaping verified. Development database role is privileged; production hardening remains. |
| PH02 | PH02-T002 Alembic and initial identity schema | PH02-T001 | COMPLETED | Migration infrastructure, identity/tenant tables, synchronized SQL artifact and isolated migration tests. | Revision `20261218_01`: upgrade/downgrade/re-upgrade, constraints and fresh SQL installation passed. Five backend tests passed. No persistent user database was modified. |
| PH02 | PH02-T005 Supabase PostgreSQL connection | PH02-T002 | BLOCKED | Configure a secure hosted connection while retaining Docker; safely isolate tests; inspect hosted schema before any migration; verify transactional behavior and migration artifact. | Verified-TLS read-only inspection and loopback API health passed; revision `20261218_07` protects against broad API-role defaults in disposable PostgreSQL. A Windows-account-encrypted database archive was created in the owner's private backup directory; archive decoding and checksum passed, but no restore test has run. The database includes Supabase Vault, and no compatible isolated restore environment is available. No hosted writes or application-data tests have run. |
| PH02 | PH02-T003 Remaining business schema | PH02-T002 | IN_PROGRESS | Catalog, inventory, suppliers, POS, orders, payments and operational schemas migrated and tested with the corresponding features. | Head `20261218_07` adds tested direct-access protection; hosted migration is pending. POS, commerce, payments, reports and audit schema remain. See PH04/05/06/07 feature tasks. |
| PH02 | PH02-T004 Fictional development sessions | PH02-T001, PH03-T001A | IN_PROGRESS | Local-only fictional customer/owner/pharmacist/cashier/warehouse sessions; disabled in production and never bypassing protected API authorization. | `/v1/dev/sessions` issues one-hour HS256 synthetic sessions with explicit development configuration; deterministic identities and memberships are seeded idempotently. Role guards and production disablement were tested. The flag cannot itself establish network isolation, so a publicly reachable server misconfigured as development remains unsafe; harden and verify isolation beyond the local loopback-only Compose configuration before completion. |
| PH03 | PH03-T001 Authentication and authorization | PH02-T001, PH02-T002 | DEFERRED | Preserve existing verified-token and server authorization foundations; defer unfinished customer auth flows until core business features are functional. | Supabase JWT verification, profiles, memberships, and backend role checks remain intact. Registration, email verification, password recovery, account linking and live-provider verification are postponed by the owner. |
| PH03 | PH03-T001A Active pharmacy membership authorization | PH03-T001 (verified-token foundation), PH02-T002 | COMPLETED | Read only the authenticated subject's active memberships; deny cross-tenant access and unauthorized roles; fail closed on database errors; exercise real PostgreSQL and API tests. | `backend/app/database.py`, `backend/app/pharmacies.py`, tests and API/security docs. 45 backend tests passed on SQLite and disposable PostgreSQL; no migration or membership writes. Relevant commit: this checkpoint. Transactional authorization for writes is not included. |
| PH03 | PH03-T001B Customer profile provisioning | PH03-T001A, PH02-T002 | COMPLETED | Provision and read only the verified subject's profile idempotently; reject privileged fields and do not create staff memberships; verify rollback, retries and isolation in disposable PostgreSQL. | `backend/app/profiles.py`, tests and API/security docs. Full suite: 71 passed, one SQLite concurrency variant skipped; PostgreSQL concurrency and commit-failure tests passed. Existing schema only; no Supabase registration, login or profile editing. Relevant commit: this checkpoint. |
| PH03 | PH03-T002 Google OAuth | PH03-T001 | DEFERRED | Secure supported flows tested per platform after core business workflows. | Temporarily postponed by the owner. Google Cloud client IDs, authorized redirects/platform identifiers and Supabase redirect configuration will still be required in the final auth phase. |
| PH04 | PH04-T001 Catalog and inventory schema | PH02-T002, PH03-T001A | COMPLETED | Versioned tenant-scoped schema for categories, catalog/listings, barcodes, locations, shelf positions, batches, balances, movements, alerts and transfers; constraints and generated SQL tested in disposable PostgreSQL. | Revision `20261218_02`, generated SQL, schema tests and docs. Upgrade/downgrade/re-upgrade passed; the schema checkpoint full suite passed 77 tests with one intentional SQLite concurrency skip. Checkpoint `7b40d9d`. |
| PH04 | PH04-T001B Catalog API | PH04-T001, PH03-T001A | COMPLETED | Tenant-scoped category and product operations/search, custom draft products, barcode validation/lookup, no unverified medicine publishing, and PostgreSQL API tests. | `backend/app/authorization.py`, `backend/app/catalog.py`, `backend/app/main.py`, API tests/docs. Full suite passed 92 tests with one intentional SQLite-only concurrency skip on a newly migrated disposable PostgreSQL 17 database. Pylance and `compileall` passed. No external provider or Flutter UI. Pushed as `216e6f5`; documentation follow-up `dfa2f78`. |
| PH04 | PH04-T001C External catalog/provider integration | PH04-T001B | BLOCKED | Integrate a licensed, documented Egyptian catalog source with provenance and permission to use. | No provider agreement, authorized API/import specification, or credentials. See `CATALOG_PROVIDERS.md`; local pharmacy catalog can proceed. |
| PH04 | PH04-T002 Inventory API | PH04-T001, PH03-T001A | COMPLETED | Transactional batch receiving, exact cost, nonnegative balance, idempotency, audit, FEFO availability and concurrent stock tests. | Migration `20261218_03`, `backend/app/inventory.py`, PostgreSQL API tests and docs. Upgrade/downgrade/re-upgrade passed; full suite 97 passed, one intentional SQLite-only concurrency skip; compilation passed. Includes idempotent concurrent receipts, atomic rollback, exact repeated-lot costs, role/tenant checks, and expired/reserved/inactive-location exclusion. Backend slice only; no Flutter inventory UI, adjustment, or reservation workflow. Commit `3fe479c`. |
| PH04 | PH04-T003 Smart shelves and alerts | PH04-T002 | COMPLETED | Tenant-scoped storage-position management, configurable product/location thresholds, and idempotent low/out/near-expiry/expired alert reconciliation derived from real balances. | Migration `20261218_04`, position create/list, threshold upsert, manual alert reconciliation/listing; PostgreSQL concurrency, tenant/role, expiry, reserved-balance and dedup tests. Fresh PostgreSQL full suite: 98 passed, 1 intentional SQLite-only concurrency skip; `compileall`, migration upgrade/downgrade/re-upgrade and generated SQL artifact test passed. No scheduler, notification delivery, or Flutter shelf UI. |
| PH04 | PH04-T004 Stock transfers | PH04-T002 | COMPLETED | Tenant-scoped transfers between locations and storage positions, with optional batch selection or FEFO allocation, atomic stock conservation, idempotency, and auditable movement history. | Migration `20261218_05`, position-level balance uniqueness and transfer endpoint/detail; explicit/FEFO batches, active location/position validation, reserved/expired exclusion, transaction rollback, paired movements and idempotent retries. Final fresh PostgreSQL suite: 103 passed, 1 intentional SQLite-only concurrency skip; `compileall`, SQL artifact, upgrade/downgrade/re-upgrade, legacy-row backfill/guard and Pylance checks passed. Backend only; no transfer UI, cancellation, draft, or offline flow. Pushed as `34b3e52`. |
| PH04 | PH04-T005 Catalog/inventory operations UI | PH01-T005, PH04-T001B, PH04-T002, PH04-T003, PH04-T004 | IN_PROGRESS | Figma-aligned Flutter product/inventory/shelf/alert/transfer screens using BLoC, real APIs, Arabic/English, RTL and tests. | Catalog UI provides category/product listing, local search/category filters, category creation, and unverified draft creation. Added paginated `GET /inventory/products` with tenant/role authorization, location/batch detail, exact costs, per-location minimum thresholds, and expired-stock availability exclusion; Flutter inventory screen provides location/type/search filters and pagination. Full backend suite passed 114 tests with 1 intentional SQLite-only skip on fresh disposable PostgreSQL 17; `flutter analyze`, all seven widget tests, and Web build passed. Client tests use fakes, so live API integration remains unverified. Inventory checkpoint `44396b7` is pushed. Smart-shelf, alert and transfer UI, catalog edit/archive/publish flows remain. Migration head remains `20261218_06`; no schema change. |
| PH05 | PH05-T001 Suppliers and purchases | PH04-T002, PH04-T003 | IN_PROGRESS | Tenant-scoped supplier directory and purchase receiving with exact costs, active-role authorization, duplicate-invoice prevention, atomic batches/balances/movement audit, and PostgreSQL API tests. | Backend slice verified and pushed as `bf10301`: migration `20261218_06`; supplier CRUD/archive and purchase post/list/detail. Added active-location listing at `/inventory/locations` without a schema change. Fresh PostgreSQL 17 run of `backend/tests/test_inventory_api.py`: 21 passed, including aggregate inventory listing, active/tenant/role-scoped locations. Flutter supplier creation, purchase history, and multi-line purchase receiving use the API repository; all seven widget tests pass with fakes, so live client/API integration is not yet verified. Supplier edit/archive, discounts/taxes, invoice attachments, supplier-payment settlement, and reports remain incomplete. |
| PH05 | PH05-T002 POS, sales and returns | PH04-T002, PH05-T001 | NOT_STARTED | Server-priced atomic sales, receipts, safe returns/refunds and inventory audit. | No implementation/tests. Do not blindly restock returned regulated products. |
| PH05 | PH05-T003 Reports, staff and settings | PH05-T001, PH05-T002 | NOT_STARTED | Authorized reports, employee management, settings and audit-history workflows. | No implementation/tests. |
| PH06 | PH06-T001 Customer shopping | PH03-T001, PH04-T001 | NOT_STARTED | Tenant-scoped storefront, favorites, cart and profile tested. | No implementation/tests/commit. |
| PH06 | PH06-T002 Orders and delivery | PH04-T002, PH06-T001 | NOT_STARTED | Server-validated checkout, reservations, coverage, order lifecycle and prescription controls tested. | Clinical/legal review required before enabling regulated flows. |
| PH07 | PH07-T001 Payments and integrations | PH06-T002 | NOT_STARTED | COD, approved gateway/webhooks, manual InstaPay verification, notifications and scanners tested. | Authorized provider and configuration needed. |
| PH08 | PH08-T001 CI and release readiness | PH02-T003, PH05-T001, PH06-T002, PH07-T001 | IN_PROGRESS | Platform builds, integration/security tests, documented deployment and approvals verified. | Backend CI passed; no platform CI or deployment. iOS requires macOS and release verification remains incomplete. |
| PH08 | PH08-T001A Backend CI | PH02-T002, PH03-T001B | COMPLETED | Run backend tests against migrated disposable PostgreSQL in GitHub Actions without production secrets, and verify an actual workflow run. | GitHub run `50322746304` succeeded on `17e6e08`: 71 passed, one intentional SQLite concurrency skip. Pinned Node 24 actions and disposable PostgreSQL; no production secrets or deployment. |

## Supabase-native rebuild tracking (authoritative)

| Phase | Task | Dependencies | Status | Acceptance criteria | Modified files / tests / commit / remaining issues |
| --- | --- | --- | --- | --- | --- |
| SB01 | SB01-T001 Supabase scaffold and first catalog migration | Repository and requirements audit | IN_PROGRESS | Establish Supabase CLI config and ordered SQL history; isolate application schema; add verified RLS/RPC catalog foundation; synchronize full SQL artifact; update architecture docs; retain Flutter testability. | Added isolated global product origin/market evidence, ingredients, variants, owner/pharmacist search RPC with bounded pagination and safe selection RPC that requires pharmacy price and creates a draft. `SupabaseCatalogRepository` calls global search/selection; HTTP-fake tests cover both request contracts. `flutter analyze` passed; all 16 Flutter tests passed; generated full SQL artifact synchronized and `git diff --check` passed. No PostgreSQL parser/integration, live database, RLS or RPC execution; catalog repository is not wired to the screen or DI, and provider adapters remain absent. |
| SB01 | SB01-T002 Isolated Supabase migration validation | SB01-T001 | BLOCKED | Apply, RLS-test, RPC-test, rollback/reapply and inspect grants using a disposable Supabase branch/project only. | No isolated project/branch credentials or verified restore target available. Do not execute against the application database. |
| SB01 | SB01-T003 Flutter Supabase runtime and identity context | SB01-T002 | BLOCKED | Initialize official SDK with public build-time config; use real isolated Auth test identities and active pharmacy memberships, with no development bypass. | Publishable key and isolated fictional Auth identities are not configured. Existing debug session flow issues legacy FastAPI tokens and cannot authorize Supabase requests. |
| SB02 | Supabase inventory, suppliers and transaction RPCs | SB01-T002 | NOT_STARTED | Reimplement inventory ledger, batches/FEFO, thresholds, shelves, transfers, suppliers/purchases with RLS, atomic/idempotent RPCs and isolated concurrency tests. | Legacy Python behavior is reference only; no Supabase inventory schema/functions yet. |
| SB03 | Remaining Supabase pharmacy and customer features | SB02 | NOT_STARTED | Deliver POS/returns, orders, storefront/cart/checkout, reports, staff/settings and notifications with verified authorization and transactions. | External providers/payments remain gated on authorization/credentials; no implementations yet. |
| SB04 | Flutter repository migration and legacy retirement | SB01-T003, SB02, SB03 | NOT_STARTED | Replace every FastAPI-dependent data source and dev-session bypass; preserve feature behavior/tests; remove only exclusive obsolete backend/Docker/Python files after dependency audit. | Legacy backend and API routes remain in the worktree until replacements prevent breaking current clients. |
| SB05 | Release and full-stack verification | SB04 | NOT_STARTED | Verify isolated Supabase integration, four Flutter targets, Cloudflare build/configuration, security and responsive EN/AR UI. | No live Supabase or Cloudflare test/deployment. |

## Current cross-layer tracking

| Feature | Database | Backend | Frontend | Integration | Testing |
| --- | --- | --- | --- | --- | --- |
| Supabase business database | New `greencare` schema migration not applied; hosted schema was not inspectable during this checkpoint | No Supabase business API runtime yet | No privileged credentials in client | Hosted connection and Flutter integration unverified | SQL artifact sync passed; no PostgreSQL/RLS/RPC execution |
| Development sessions | Fictional rows require an isolated development database | Environment- and role-gated; public-network isolation not independently enforced | Existing debug workspace selector | Local Compose only; hosted development isolation unverified | Production disablement tested; public-network bypass not ruled out |
| Global catalog and providers | Local schema includes provenance, market evidence, ingredients, variants, barcodes, search and safe selection; not applied | Supabase RPC contracts and repository calls implemented; no provider adapters | Basic catalog screen remains legacy-wired; global search/configuration UI incomplete | No authorized external integration or live Supabase connection | Flutter fake-HTTP tests and analysis pass; database/RLS/provider end-to-end tests absent |
| Inventory, shelves and transfers | Batch, movement and transfer schema exists | Existing APIs; no POS/reservations | Inventory read-only; location reset and search race fixed; shelf/transfer screens absent | Live Flutter/API/database flow unverified | PostgreSQL transactional tests passed; Flutter analysis and 9 widget tests passed; end-to-end absent |
| Suppliers and purchases | Schema exists | Supplier/purchase APIs exist | Initial screens exist | Live Flutter/API/database flow unverified | PostgreSQL and fake-repository widget tests; no end-to-end test |
| POS, customer shopping, orders, reports and payments | Incomplete | Incomplete | Incomplete | Not integrated | End-to-end not run |

### Supabase rebuild cross-layer checkpoint

| Slice | Database | Server/API | Frontend | Integration | Testing |
| --- | --- | --- | --- | --- | --- |
| Catalog identity and schema | One local, unexecuted migration; full SQL artifact synchronized | Four local catalog RPCs; RLS policies not live-tested | SDK dependency and search/selection repository methods added; catalog screen remains legacy-wired | No Supabase connection or real Auth identity | Flutter analyze and 16 tests passed; earlier web build passed; PostgreSQL/RLS/RPC remain unverified |
| Legacy retirement | Not applicable | Legacy FastAPI still present | HTTP/Dio and debug session repositories still present | Existing widgets rely on fakes | Do not remove until replacement slices and references are verified |
