# Changelog

## 2026-12-24

- Connected customer favorites to existing Supabase storage with account isolation,
  current server prices/availability, bilingual search and paginated saved lists.
- Added retry-safe desired-state save/remove RPCs, repeated-tap protection and
  stale pharmacy/account response handling. Preserved previous storefront API.
- Applied migration17 and rollback-tested privacy/paging/prices; no real owner or
  inventory resets. Phone testing remains deferred; full customer checkout pending.

## 2026-12-23

- Added independent Supabase passkey login after logout with required device
  verification, account-scoped credential metadata and no revoked-session replay.
  Personal sessions stay open until explicit logout/server invalidation.
- Replaced decorative interface icons with shared semantic glyphs; preserved
  emblem/Google mark. Added interactive smooth sales chart and animated counters.
- Simplified Settings, added explicit current location/manual coordinates and
  radius/named-area delivery coverage through audited owner-only RPCs.
- Applied additive migration 16; rollback integration/tenant/idempotency checks
  pass. Added native WebAuthn adapter tests and labelled responsive screenshots.
  Phone testing deferred; full visual parity/native passkey acceptance pending.

## 2026-12-22 — durable sessions, fresh biometric unlock and desktop callbacks

- Await native session persistence before accepting login/switch success; remove
  mixed-algorithm Android storage and duplicate biometric refresh-token writes.
- Require an explicit OS biometric check for every unlock. Show saved-session lock
  separately from login, with password fallback; preserve lock across refresh/retry.
- Add Windows per-user custom OAuth protocol/instance forwarding and bounded
  account-connection retry. Actual Windows close/reopen retains the ready session.
- Keep back/workspace and actions horizontal on phones; use a clear translation
  icon. Analysis clean, 189 tests/three skips, six Edge tests; supported builds pass.
- Android updated/opened; Web published to existing Worker. Hardware biometric/
  mobile relaunch and Google consent remain pending owner confirmation.

## 2026-12-22 — direct Run configuration on every platform

- Fix main's missing-config catalog screen when Run is launched without defines:
  load the existing public config as a bundled asset and initialize real accounts.
- Preserve complete explicit overrides and isolated preview flag; reject malformed
  or nonpublic config. Add device-neutral launch files for both workspace roots.
- Update actual main smoke/regression tests: 177 pass/three live skips, analysis
  clean, preview branch passes. Web build and real Windows/Android plain runs
  succeed without extra args; phone updated without data loss. iOS needs macOS.

## 2026-12-22 — transparent Google action icon

- Remove the white tile around the existing transparent Google G in the shared
  icon component, covering login/link actions in both themes. Preserve original
  artwork and existing labelled button behavior. Analysis and the existing
  light/dark Google-button widget check pass.
- Web/Android/Windows builds pass; existing Worker published and 15 delivery
  checks pass. Windows reopened; phone disconnected, new APK not installed.
  Source CI is running separately; no fresh full-suite success claimed yet.

## 2026-12-22 — retained sessions, staff switch and provider/theme icons

- Enable native secure session persistence alongside existing Web persistence;
  retain server refresh/revocation, explicit local logout and biometric lock.
- Add same-pharmacy searchable staff switch with selected password verification,
  real Auth sessions, audit, prior-device logout and account-state disposal.
  Preserve incorrect-password session, tenant isolation and initial-password gate.
- Dynamic 3D sun/moon at all theme controls; official unmodified Google mark in
  login/link actions, independent of generic staff/user imagery.
- Fifteenth function-only migration and existing Edge update applied/tested;
  hosted rollback fixtures removed, anonymous execution denied. No account reset.
- Clean analysis; 173 Flutter tests and six mocked-network Edge tests pass.
- Web release/Android debug/Windows debug builds pass. Phone updated without
  clearing data and native Windows reopened; existing Worker published with 15
  successful HTTP/asset byte checks. Manual signed-in hardware acceptance pending.

## 2026-12-22 — compact dashboard, full lists and dimensional icons

- Two metric cards per phone/mobile-web row; compact spacing and readable values.
  Alert/order previews capped at three, with complete See more destinations.
- Protected server-paged bilingual record search, contextual filters and totals;
  shared immutable receipt cards, debounced input and stale-response protection.
- Shared PharmaIcon across application-owned UI: 31 offline CC0 3dicons assets,
  dimensional precision controls and accessible high-contrast fallback. Preserved
  brand emblem, permissions, existing business logic and user edits.
- Fourteenth additive migration applied; 65-order/65-alert rollback integration
  test and security postflight pass. No scenario reseed or account reset.
- Final regression: clean analysis, 159 tests pass/three live skips; 23 focused
  layout/interaction checks and 16 labelled widget renders. Web/Android/Windows
  builds pass; phone updated/opened and responsive native Windows app opened.
- Existing Worker published, 12 HTTP/asset byte checks pass; no DNS/purchases.
  Hardware visual/animation acceptance and direct Figma parity remain pending.

## 2026-12-21 — native Android/Windows verification

- Built, installed/updated and opened Android on the actual connected phone;
  preserved app data and accounts. Addressed native Impeller glass-opacity errors
  using Android-specific slide/translation while retaining other-platform fades.
- Prepared repeatable local Windows plugin junctions; owner approved installation
  of missing signed Microsoft C++/CMake/ATL components. Added target-scoped MSVC
  compatibility for local_auth_windows 2.0.2; native Windows debug build passes.
- Opened responsive PharmaSuite desktop window; startup logs clear. Both native
  apps left open. Analysis clean, 136 tests pass / three live skips. No hosted
  mutations, credentials, device security changes or production-signing claims.

## 2026-12-21 — live pharmacy workspace and scoped development scenarios

- Connected real dashboard, sales chart, POS, orders/immutable receipts,
  reports/alerts, owner settings and transfer UI to protected Supabase RPCs.
- Added atomic FEFO POS with immutable price snapshots, exact EGP, idempotent
  retries, stale-price/stock validation and separate demo revenue. Preserved
  medicine publication/dispensing restrictions and tenant isolation.
- Fixed shelves truncation at 100 balances, Arabic/commercial ordering,
  inventory Data API error handling, demo/SKU labels and expired-stock eligibility.
- Applied three additive migrations; rollback-only stock/security tests pass.
  Seed rollback validation produced 130 products, 520 balances/batches, 260
  positions and five demo orders, then left no scenario records behind.
- Owner approved a real email after the initial fake-email proposal was rejected.
  Provisioned `elshaab` securely with mandatory initial password change and one
  pharmacy-owner membership; existing `hussam` untouched. Persisted 130 products,
  520 batches/balances, 260 positions, two locations and three suppliers per tenant.
- Six Hussam training orders include one successful concurrency test; a competing
  request failed stock validation. New-owner gate remains active, so El-Shaab has
  zero sales. Stock ledger, tenant isolation and idempotent seed rerun pass.
- 135 tests pass / three live skips; clean analysis, release Web and Android debug
  builds pass. Added 24 responsive operational widget renders; live visual
  comparison remains pending. No paid infrastructure or genuine prices invented.
- Deployed existing Worker version `7e41ba3e-803c-410f-b606-0dff6449aa24` with
  preserved variables. Exact formatter (92 files) and 13-migration artifact checks pass.
- Pushed implementation `51ac325`; CI run `50840022732` passed every Flutter and
  SQL artifact check. Nine hosted byte/asset checks pass. Credentials excluded;
  unrelated local `.metadata` changes remain preserved outside this commit.

## 2026-12-20 — approved pharmaceutical glass design

- Applied the new owner references globally with slate-blue/graphite/emerald
  Light/Dark artwork, interpolated ThemeExtension and nine shared glass components.
- Preserved all pending customer-mode/logo work and existing business callbacks;
  no schema, RLS, Auth or live product-data mutation. Decorative art adds no
  pharmaceutical identity/price claims or mock production data.
- Selected pinned official `animations` 3.0.0 after evaluating flutter_animate,
  Rive and Lottie. Added grouped bounded blur, adaptive frame, fade-through,
  stagger/hover/press, dialog frost and accessible skeletons.
- Analysis clean and 101 local tests pass / three live skips. Saved all-screen
  Light/Dark before/after widget evidence and responsive customer variants.
  Fixed mobile overlay clipping and waited for asset decoding in visual captures.
- Final release Web/Android debug builds passed; deployed existing Worker version
  `e50e1995-dfba-4b3b-85c0-9258477213cf` with preserved remote variables.
  Implementation `d6419fb` is pushed; remote CI run `50678876533` passed every
  Flutter and SQL-artifact step. Nine deployed HTTP/asset checks pass.
  Windows host requires plugin symlink support and
  iOS requires macOS. Direct browser/device/reference timing acceptance pending.

## 2026-12-20 — customer access and visual refinement

- Added account-preserving admin customer view and workspace return, using the
  existing safe published-product RPC. Added bilingual search/pagination, details,
  genuine EGP promotional labels and visit-only favorites; no demo checkout.
- Refined shared dark colors into charcoal surfaces with emerald accents,
  improved account-security hierarchy and softened shared accessible motion.
- Edited the 3D logo for broader forms/tighter padding, added density-aware
  rendering and regenerated native/PWA icons; original logo is preserved.
- Analysis clean; 94 local tests pass / three live skips. Added identity/route,
  data projection, paging, stale response, contrast and 12 responsive variant
  checks. Widget renders are labelled test evidence; browser/Figma tools absent.

## 2026-12-20 — PharmaSuite identity, accounts and live operations

- Pushed runtime milestone `fadf64d`; repeated PR creation remains blocked by
  GitHub integration 403. Follow-up preserves Supabase/app_links native callback
  ownership and adds required AppCompat biometric themes; Android rebuild passes.
  Google OAuth initiation uses the expected provider/callback; consent is pending.
  Remote CI run `50644780265` passed all Flutter and SQL artifact checks.
  Native checkpoint `8083616` is pushed; its remote CI run `50645351819` also
  passed every check. Final follow-up records evidence in documentation only.

- Renamed product/origin to PharmaSuite while preserving package/schema/history;
  added generated 3D logo and Android/iOS/Web/Windows icons with a shared wordmark.
- Applied three inspected additive migrations: accounts/provisioning/audit plus
  business tables and protected receiving/storage/supplier/inventory functions.
  Ten migrations now match hosted history; all 43 application tables use RLS.
- Deployed identity-verifying account Edge Functions and provisioned the requested
  initial admin through Auth Admin. Disabled public signup/email confirmation,
  preserved Google provider secrets and configured Web/mobile identity linking.
- Added bilingual responsive login, first-password gate, old-password change,
  platform pharmacy/owner and owner staff provisioning, optional Android biometric
  session vault and live Supabase repositories. No password in the app/repository.
- Passed 13 hosted Auth checks and rolled-back positive SQL workflow checks with
  real isolated identities; removed only their three tagged users. Clean analysis,
  77 local tests pass / three live skips; release Web and deployment dry-run pass.
- Added pinned Wrangler/Cloudflare build configuration and setup documentation.
  Direct visual tools remain unavailable; Google consent and device biometrics
  remain pending. Transaction workflows and verified catalog coverage are partial.

## 2026-12-19 — Smart Shelves and shared accessible motion

- Added a separate preview storage hierarchy, searchable named/classified
  cabinets/shelves/drawers, product-location reveal/highlight, breadcrumbs,
  expandable drawers and local create/rename dialogs. Preserved inventory
  linkage and rejected duplicate codes/invalid parents. No live stock writes.
- Added shared motion tokens, RTL-aware route transitions, shared dialog styles,
  customer tab/theme transitions and persistent collapsible management navigation.
  Reduced-motion expansion bypasses animated layout; no repeating effects.
- Clean analysis and 70 local tests passed (three live skips); focused tests
  cover 12 viewport/language/theme cases and intermediate navigation frames.
  Saved clearly labelled widget renders and a 17-screen pending comparison
  checklist. Actual Figma/browser/native tools were unavailable; visual fidelity,
  exact animation fidelity and hardware smoothness remain pending.
- Final 16 focused tests and exact CI format check pass after the last selection/
  font refinement. Debug Web and Android builds pass; Windows check recorded in
  the implementation status. iOS needs macOS tooling.
- Corrected two formatting-only failures identified in remote `cb56571` CI.
  PR creation returned GitHub integration 403; no PR/protection bypass occurred.
- Pushed code checkpoint `eda84d0`. GitHub Actions run `50522323994` passed all
  checks, including release Web and SQL artifact verification. Preserved a
  reviewable PR draft separately because the connector cannot create it.

## 2026-12-19 — pricing workbench and catalog review states

- Added bilingual responsive pricing evidence, package/source attribution,
  regular-price editing, reviewed official-price application, offer discount
  preview, Cairo schedule inputs, edit/cancel and price audit history. Reused
  existing tenant-protected RPCs; no schema or financial architecture recreation.
- Added a separately injected temporary preview pricing repository and retained
  edits across management navigation. Protected medicine changes remain locked.
  Added review-state badges/filters without granting client verification powers.
- Fixed early dialog-controller disposal and offscreen catalog tests. Adapter,
  idempotent-retry, overlap, navigation persistence, schedule/cancel/history and
  narrow Arabic tests pass. Clean analysis; 54 local tests pass, three live skips;
  seven-migration SQL artifact unchanged and synchronized. Platform build results
  are recorded in IMPLEMENTATION_STATUS.md.
- Visual parity, authoritative medicine verification and real transaction price/
  stock integration remain incomplete. No new verified catalog data or live
  authorized mutation coverage is claimed. Prior `39641f2` CI is confirmed green.

## 2026-12-19 — reconstruction, Egyptian references and EGP foundation

Code checkpoint `ba35960` pushed to `development/supabase-runtime`; remote CI
run `50422652519` was in progress at handover. No main/forced push.

- Preserved the inherited six-file visual batch; fixed its sidebar overflow and
  scroll-test failures. Bundled approved Manrope/DM Sans/Arabic typography with
  font licenses. Shared styling reaches all preview destinations; visual parity
  remains unverified because browser/native inspection tools are unavailable.
- Added live attributed Egyptian community search with caching/throttling and
  synchronized 1,000 pinned, unverified candidates to Supabase. No clinical
  descriptions, official prices, stock or manufacturer/origin claims inferred.
- Applied tenant-protected EGP pricing/offers, regulatory review/publishing
  guards, idempotency, Cairo scheduling, audit and server quotes. Moved elevated
  implementations to the private schema while preserving RPC signatures.
- Added exact-money/offer and immutable sample-history tests, shared price UI
  and isolated management offer editor. Live business integration remains
  incomplete. Catalog/pricing SQL tests roll back fully; public SDK checks pass.
  Final analysis/45 local tests and all three separate live catalog tests pass;
  preview Web and Android debug builds pass. Windows/iOS were not rerun.

## 2026-12-19

- UI-REBUILD-001: expanded fictional reports, staff, settings, customer cart,
  checkout, orders and profile previews. Analysis, 41 tests and debug Web build
  passed; two live tests skipped. Desktop cart inspected; mobile capture clipped
  and visual parity remains unverified. No real orders or payments.
- UI-REBUILD-001: added remaining preview destinations, inventory-row shelf
  and alert views, reporting/staff/settings panels and customer reference
  browsing, categories and local favorites. Cart/orders/profile remain
  unavailable placeholders. Analysis, 39 tests and debug Web build passed;
  two live tests skipped. Complete visual parity and real workflows remain
  unfinished.
- UI-REBUILD-001: added isolated POS basket/search and fictional order
  filtering/details, five-destination mobile navigation and dashboard links.
  No payment, stock or clinical writes. Analyzer and 36 local tests passed;
  two live tests skipped. Desktop inspection preceded a tested column fix;
  mobile and final visual parity remain unverified.
- UI-REBUILD-001: introduced shared theme tokens, responsive management
  navigation, preview theme/language/experience switching and a partial
  dashboard using isolated fictional inventory. No simulated sales or orders.
  Analysis and 34 local tests passed; two live tests skipped. Debug Web
  inspected at desktop and requested mobile width, but mobile capture clipped.
  Visual parity and most requested screens remain unfinished.
- UI-REBUILD-001 (in progress): directly inspected the current GreenCare
  Figma site, both navigation sets and representative interactive states;
  documented measured shell values and per-screen implementation gaps. Some
  automated screenshots showed viewport mismatch, so visual parity is not
  verified. No UI, database or authentication changes.
- SB01-DEMO-001: added an opt-in debug-only preview for existing fictional
  supplier, local catalog and inventory screens, plus the real public
  reference catalog. Demo purchases are disabled and ephemeral changes are
  discarded on exit. Analysis and 33 local tests passed (two live tests
  skipped), plus the flag-enabled entry test. Browser checks exercised both
  choices and real public catalog results; a release Web build with the flag
  enabled did not show demo. No hosted writes or Auth changes.
- SB02-UI-002: require a specific matching location before showing stock
  under pharmacy/warehouse type selections, preventing all-location stock
  from being mislabeled. EN/AR localization, analysis and 27 local tests
  passed (two live tests skipped). Multi-location aggregation and runtime
  management integration remain unimplemented.
- SB02-UI-001: added a prioritized feature checklist and improved the injected
  inventory UI. Changed filters no longer display stale stock after a failed
  load; keyboard-scanner submit and localized clear-search are supported.
  Dart formatting, localization generation, analysis and 26 local tests passed
  (two live tests skipped). No physical scanner, live inventory, database
  write or protected management runtime was verified.

## 2026-12-18

- SB01-T005: fixed retry to request the failed catalog page or new-search
  offset, with unit and widget regression tests. Formatter, analyzer, 23 local
  tests, both opt-in live SDK tests, Android debug build and configured Web
  build passed; Web retains the icon-font warning. Windows build is blocked
  by host symlink support. Read-only metadata confirmed 3 migrations, RLS on
  11 tables and 39 unverified Open Beauty Facts records; no hosted writes.
- Applied three additive migrations on the owner-designated development project.
  Added public read-only non-medicine reference RPC/policies while preserving
  authenticated pharmacy writes. Verified all 11 tables have RLS; scoped SQL
  denial/constraint checks passed twice and exact fixtures were rolled back.
- Integrated real Open Beauty Facts Egypt-filtered API synchronization: 39 named
  attributed records from one bounded page. Runtime SDK/DI/catalog now reads
  Supabase data using only public configuration. All records remain unverified;
  no medicine registration, origin, images, pharmacy prices or stock inferred.
  OFF returned an access restriction; no bypass or food import.
- Analysis and 21 local tests passed; both opt-in live SDK tests passed; the
  runtime-configured Web build passed. Added source/license notices and replaced
  obsolete Python/PostgreSQL CI with Flutter checks. Preserved commits published
  to the explicitly authorized development branch; main is unchanged.

- Local milestone `8d498e7` records the preserved rebuild and catalog/inspection
  work. Automatic approval review rejected pushing to `origin main`, citing
  direct default-branch mutation and broad contents without explicit trusted
  user approval. Publication remains blocked; no alternate push was attempted.

- SB01-T001A: continued the inherited rebuild with a standalone Arabic/English
  global catalog page and token-free repository contract. Added query/barcode/
  type filters, bounded pages, explicit local price/cost/category/minimum stock,
  draft selection, stale-result handling and duplicate-submit protection.
  Pinned Supabase Flutter to the already locked 2.18.5; offline dependency
  resolution passed without changing package versions.
  Formatting, analysis, all 20 Flutter tests and Web build passed; known icon
  font warning remains. No runtime routing or live provider integration yet.
- Verified official Supabase CLI login/link and read-only management SQL on
  the requested project. Added reproducible metadata inspection and documented
  absent app schemas/history, empty public tables, broad default grants, and
  absence of preview branches. Fixed outer-column qualification and NULL page
  bounds in the local unapplied SQL; regenerated/verified the full artifact.
  No hosted writes or database integration tests; isolated branch approval is
  the next gate. Existing uncommitted rebuild work was preserved.

- Retried the owner-updated connection with `verify-full` and URL-decoded
  credentials. The Supabase session pooler again rejected password
  authentication; format checks found the expected host/port/username shape
  and no placeholder. No query or database write ran. Updated the catalog
  form to use the active repository's supported product kinds, preventing
  incompatible HTTP API submissions while retaining the Supabase choices.
  Flutter analysis and all 16 tests passed; the compatibility test uses a
  fake repository.
- Retried read-only hosted PostgreSQL inspection using the corrected local
  connection file, URL-decoded credentials and `verify-full`; database
  authentication was rejected before any query or write. A subsequent
  sanitized check confirmed well-formed percent escapes, matching password
  decoding, and a session-pooler password-authentication error. Hardened
  catalog refresh against stale results and closure during a pending load;
  Flutter analysis and all 15 tests passed.
- Expanded the local Supabase catalog migration with provider-linked origin and
  Egyptian-market evidence, ingredients, variants, owner/pharmacist global
  search, and draft-only pharmacy selection using explicit local prices.
  Added corresponding repository methods and focused fake-HTTP tests. Flutter
  analysis passed and all 13 Flutter tests passed. The full SQL artifact was
  regenerated and synchronized. No SQL parser, live Supabase connection,
  database write, provider API or RLS/RPC integration test was run.
- Began the owner-directed Supabase-native rebuild: replaced active architecture
  and setup guidance, added a `greencare`/`greencare_private` CLI project config
  and first local-only identity/catalog SQL migration with RLS and draft-only
  creation RPCs. Added the official Flutter SDK dependency and deterministic
  combined-migration sync/verify script. Flutter analyze passed, all 9 widget
  tests passed, and the Web build succeeded with CupertinoIcons/Wasm warnings.
  Migration syntax, RLS behavior and RPCs are not yet database-tested; no
  hosted writes were made. `flutter pub add` returned a Windows plugin
  symlink-support error after dependency files were updated; follow-up
  analysis, widget tests and Web build passed. See
  `docs/SUPABASE_MIGRATION_PLAN.md`. Supabase CLI 3.7.0 validated the local
  project config; no remote connection or database migration was attempted.
- Fixed the inventory location selector so users can return to all locations
  and a pending search cannot revert a newer location selection. Flutter
  analysis and all 9 widget tests passed, including focused regression cases.
  The web build succeeded with the existing icon-font and Wasm warnings.
- Created a Windows-account-encrypted PostgreSQL archive in the owner's chosen
  private directory over verified TLS. The archive table of contents and full
  offline decoding passed, a checksum was recorded, and a read-only comparison
  matched all 40 source ordinary tables to archive data entries. No restore
  test or hosted migration has run; Supabase-managed services and Vault-key
  recovery remain unverified.
- The owner confirmed that no verified hosted backup exists and requested
  backup and isolated-restore verification before migration. Read-only
  metadata identified Supabase Vault in the hosted database; the local
  PostgreSQL installation lacks that extension. Restricted the supplied
  connection file's broad inherited Windows permissions. No backup, restore
  or hosted migration has been performed.
- Verified a read-only TLS Supabase connection and real loopback FastAPI
  health requests without accessing application records; an untrusted CA was
  rejected. Found no GreenCare tables in `public` but detected broad default
  grants to Supabase API roles.
  Added locally tested migration `20261218_07` to enable RLS and revoke direct
  API-role access in the same transaction as the business schema. On isolated
  PostgreSQL 17, fresh upgrade, protected downgrade/re-upgrade and the full
  suite passed: 130 tests, 2 intentional skips. Hosted migration and recovery
  readiness remain pending.
- Added backend/Alembic configuration for one hosted PostgreSQL URL with
  verified TLS, a bounded connection pool and explicit rejection of unverified
  transaction-pooler connections. Fixed a schema-test fixture that validated
  the disposable URL but connected using unrelated application settings.
  The complete backend suite passed 128 tests with one intentional SQLite
  concurrency skip on disposable PostgreSQL with synthetic TLS; hostname
  mismatch and ambiguous test-database overrides were rejected. No hosted
  database was accessed or migrated.
- Updated the owner-directed Supabase database priority and expanded the
  preliminary catalog-source assessment. Egyptian provider authorization,
  actual coverage and live integration remain unverified.
- Cloned the existing repository and inspected the available development tools.
- Inspected the GreenCare prototype, both navigation trees, representative
  dialogs, desktop/mobile, English/Arabic, and light/dark states.
- Created the documentation baseline; byte-for-byte copies of both supplied
  specifications were checked against their SHA-256 hashes.
- Created the four-platform Flutter project and localized setup-status screen.
  Analysis and three widget tests passed; web, Android debug and unsigned
  Android release builds passed. Windows build reported a missing Visual
  Studio toolchain; iOS was not built.
- Added a development-only PostgreSQL/Compose stack and FastAPI liveness and
  readiness endpoints. Four backend tests passed; isolated persistence and
  database-unavailable behavior were verified.
- Added Alembic, the initial identity/pharmacy/membership migration and its
  generated complete SQL artifact. Five backend tests passed; migration
  upgrade, downgrade, constraints and fresh SQL were verified in disposable
  PostgreSQL databases.
- Added asymmetric Supabase JWT verification and a subject-only identity
  endpoint. Twenty-two backend tests passed, including generated-key signature
  and claim tests. Live user authentication and tenant authorization remain.
- Added read-only active-membership discovery and tenant checks, plus an
  explicit role-allowlist dependency for future endpoints. The 45-test backend
  suite passed against SQLite and a freshly migrated disposable PostgreSQL 17
  database. Registration, staff administration, operational permissions and
  live-token/session-revocation verification remain unfinished.
- Added transactional, idempotent self-profile provisioning and retrieval.
  The full backend suite passed 71 tests with one intentional SQLite
  concurrency skip, including PostgreSQL concurrent retries and commit
  failures. No account registration or membership creation was added.
- Added a backend GitHub Actions workflow using an isolated PostgreSQL service
  and no production credentials. GitHub run `50322746304` succeeded at
  `17e6e08` with 71 tests passed and one intentional SQLite skip; the
  updated actions run on Node 24.
- Added Alembic revision `20261218_02` for tenant-scoped catalog and inventory
  foundations, the movement-ledger immutability trigger, and the synchronized
  full SQL artifact. The complete backend suite passed 77 tests with one
  intentional SQLite concurrency skip on disposable PostgreSQL; migration
  downgrade and re-upgrade passed.
- Added tenant- and role-protected pharmacy catalog endpoints for categories,
  custom draft products, product updates/listing state, barcode checks and
  lookups, and verified local-reference search. The PostgreSQL-backed backend
  suite passed 92 tests with one intentional SQLite-only concurrency skip;
  EAN/UPC and UPC-E test vectors exposed and fixed EAN-13 checksum weighting.
  No external provider or Flutter catalog UI was added. Checkpoint:
  `216e6f57484dade6a9d5ed0f1d30ab747bc4d421`.
- Added `20261218_03` and inventory API support for transactional, idempotent
  receipt batches with exact acquisition costs and FEFO availability. Separate
  batches preserve different costs for repeated product/lot/expiry receipts.
  Migration upgrade/downgrade/re-upgrade passed; the full backend suite passed
  97 tests with one intentional SQLite-only concurrency skip. Checkpoint
  `3fe479c55fda195d2e1879e4511defbdce47f933`.
- Added `20261218_04`, tenant-scoped shelf-position create/list and per-location
  stock thresholds, plus transactional reconciliation/listing for low, out,
  near-expiry and expired alerts. A fresh PostgreSQL 17 suite passed 98 tests
  with one intentional SQLite-only concurrency skip; migration
  upgrade/downgrade/re-upgrade, generated SQL, and Python compilation passed.
  Alert reconciliation is currently manual; scheduler, notification delivery
  and Flutter shelf/alert screens remain unimplemented.
- Added `20261218_05` and backend stock-transfer confirmation between locations
  or shelf positions, with manual batch or FEFO allocation, reserved/expired
  stock exclusion, idempotent retries, atomic paired movements, source/destination
  audit and rollback protection. The fresh PostgreSQL 17 backend suite passed
  103 tests with one intentional SQLite-only concurrency skip. Upgrade and
  downgrade/re-upgrade passed on an empty disposable database; existing transfer
  history backfill was verified. Flutter transfer UI remains unimplemented.
- Deferred unfinished login/registration and Google OAuth work at the project
  owner's direction while preserving existing authentication and authorization
  foundations. PH05-T001 supplier and purchase receiving work is now active.
- Added Alembic revision `20261218_06` for pharmacy-scoped suppliers, normalized
  supplier categories, unique/idempotent purchase headers, exact purchase
  lines, and tenant/location-safe batch references. Added authorized supplier
  CRUD/archive and purchase post/list/detail APIs. Posting atomically records
  exact-cost batches, shelf balances, append-only receipt movements, and
  affected stock/expiry alerts. The fresh PostgreSQL suite passed 109 tests
  with one intentional SQLite-only skip; migration downgrade protections and
  SQL artifact synchronization passed. Flutter UI/integration, discounts,
  taxes, and invoice attachments remain incomplete.
- Added local-only fictional customer, owner, pharmacist, cashier, and warehouse
  sessions. The API seeds deterministic synthetic profiles and staff
  memberships, issues one-hour development tokens, and continues to enforce
  database role authorization. Development HS256 verification is guarded by
  explicit environment settings and is rejected outside development; local
  Compose binds to loopback. Full PostgreSQL suite passed 111 tests with one
  intentional SQLite-only skip. Account login/registration and OAuth remain
  deferred.
- Added the initial Flutter feature foundation with `flutter_bloc`, `go_router`,
  `get_it`, and `dio`, plus debug-only development-session selection and a
  localized supplier directory/create/purchase-history screen and multi-line
  purchase receiving form backed by the FastAPI client. Added an authorized
  active-location read endpoint. `flutter analyze` passed, four widget tests
  passed, and `flutter build web` succeeded with a CupertinoIcons font-asset
  warning. Tests include an Arabic 320x480 RTL layout, purchase submission, and
  role-gated controls. The PostgreSQL inventory API suite passed 19 tests on a
  fresh migrated test database. Widget tests use fake repositories, so live
  Flutter/API integration, supplier editing/archive, and other feature screens
  remain unverified and incomplete.
- Added the initial bilingual product/category catalog UI with responsive
  management navigation, category and product loading, local search/category
  filters, category creation, and custom products created as unverified drafts.
  Corrected mobile widget tests to scroll to list content and registered the
  catalog fake in every app test. `flutter analyze` passed, all five widget
  tests passed, and `flutter build web` succeeded with existing CupertinoIcons
  and Wasm dry-run warnings. Client tests use fakes; live API integration,
  catalog edit/archive/publish, and inventory/shelf/alert/transfer screens
  remain incomplete.
- Added paginated, role-authorized `GET /v1/pharmacies/{pharmacy_id}/inventory/products`
  with product/batch/location details, exact batch costs, location threshold
  overrides, name/lot/barcode search, zero-stock rows and expired-stock
  availability semantics; no migration was needed. Added a bilingual
  read-only Flutter inventory screen with location type/location/search
  filters, pagination, refresh and role-aware catalog navigation.
  Stacked the banner action on narrow layouts after the 320x480 Arabic widget
  test exposed and verified a horizontal overflow fix.
  PostgreSQL verification passed with 114 backend tests and one intentional
  SQLite-only concurrency skip; the targeted inventory API suite passed 21
  tests. Flutter analysis passed, all seven widget tests passed, and the Web
  build succeeded with existing icon-font and Wasm dry-run warnings. Live
  Flutter/API integration and inventory mutation actions remain incomplete.
