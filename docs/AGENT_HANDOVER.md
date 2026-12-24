# Agent handover

## Persistent Favorites continuation — 2026-12-24 (latest)

Continued from `35d99a9`. Both previous push CI51374724612 and PR CI51374739714
completed successfully. Previous turn stopped only because automatic approval
review reached its usage quota while updating PR description; that command did
not execute. Approval resumed normally; no bypass. Draft PR #1 remains open.

Implemented the first independent incomplete customer feature: persistent
favorites. Existing table reused, migration17 applied after live metadata/grant
preflight. New browse_customer_products and set_customer_favorite are invoker
wrappers over private active-account/identity checks, empty search_path and narrow
grants. Existing browse_storefront_products signature delegates to the same safe
projection. Favorites are filtered before pagination, prices/offers/stock current,
demo/unverified/unpublished/restricted medicine hidden. Absolute desired-state
mutations plus per-account/product locks make retries idempotent. Flutter retains
the desired state after uncertain responses, serializes taps and drops stale
pharmacy results. Existing account-keyed runtime protects staff switch boundaries.

Hosted rollback fixture test passed:45 saves with duplicate retries,40+5 paging,
Arabic search, exact changed EGP price, missing identity/wrong pharmacy and other
account isolation, unpublished hiding. It creates only temporary isolated pharmacy/
product fixtures within one rollback transaction, no new Auth users or changes to
real owners/inventory. Postflight:17 migrations, zero leftovers, missing RLS,
direct favorite writes or unsafe new functions. Both new Data API RPCs deny anon
401/42501. Advisors show the same three unrelated public/Auth warnings; no new
greencare warning. Details in CUSTOMER_FAVORITES.md.

CUA inventory retried once: apps/browsers empty; native pipe and browser host
unavailable. Direct visual acceptance remains pending. Mobile installation and
testing still deferred by owner; do not invoke ADB. Preserve unrelated .metadata,
devtools_options.yaml and editor settings. Full checkout/orders and verified
licensed Egyptian feed remain incomplete; do not label the whole app complete.

Final validation/deployment/CI results will be recorded below after completion.

- Analysis clean; full suite199 pass / three opt-in live skips. Twelve Favorites
  fixture renders reviewed at1440/768/390 in both languages/themes. Web release
  and Windows debug builds pass; no iOS host or physical mobile test.
- Worker `f89a480d-c4f3-4c9e-af31-73266be690ee` deployed with --keep-vars;
  all13 hosted HTTP/asset checks pass and match local release bytes, including
  the actual browse_customer_products/set_customer_favorite bundle integration.
  Windows process34420 opened/responding, read-only Dart phase inspection ready;
  no account details/tokens emitted. No new startup error in app stderr.
- Runtime source `293ab05` pushed normally; Draft PR #1 description updated.
  [Push CI51512421947](https://github.com/MTFOODA/PharmaSuite/actions/runs/51512421947)
  and [PR CI51512426904](https://github.com/MTFOODA/PharmaSuite/actions/runs/51512426904)
  both passed formatting, analysis, Flutter/Node tests, Web build and SQL sync.
- Android debug APK build also passed (161.5s); build only, no install/test.
  SHA256 `a3d862e6e9838597b305a50d7a7dcc3314dafa8265a567171a85422c6c31a65f`.
  Web main.dart.js SHA256
  `0e3ca515ba8ea89b8c76ff3bee8ce0da605ccdf09a18ecebb4102ee6a6ef7b24`.
  Subsequent documentation-only delivery notes do not change these binaries.

## Current passkey/visual/coverage batch — 2026-12-23 (latest)

Continued from ec129db. Latest owner request explicitly defers mobile installation
and testing; do not run ADB/install/launch the phone. Preserve unrelated .metadata,
untracked devtools_options.yaml and ignored editor settings. No account resets.

Personal sessions no longer auto-lock on restart/background. Supabase passkeys
create fresh sessions after true logout, requiring device user verification and
discoverable registration. Retain account/key IDs only, independently per staff
account. Disable revokes only the current account's remembered server credential.
Logout/staff switch never retain multiple sessions or replay revoked tokens.
The owner confirmed dashboard RP/origins saved; setup/certificate limits are in
PHARMASUITE_DEPLOYMENT.md. API experimental, isolated in passkey_session_vault;
Web uses native WebAuthn adapter. iOS passkey path stays unsupported until genuine
Apple team/Associated Domains setup, and iOS builds need macOS. New native/Web
ceremonies have mocked regression coverage, not physical acceptance.

Shared semantic outlined icons replace decorative 3D UI assets (archived source
and license preserved). Emblem/Google G retained. Smooth chart marker/tooltip
tracks selected actual day in both axes, counters animate presentation only;
reduced motion bypasses animation. Final captures reviewed for typography and
two-column compact metrics. Sixteen labelled widget images and 17-screen checklist
under visual-verification/refinement-2026-12-23; not live Figma comparisons.
CUA browser/native host unavailable and direct Figma retrieval failed. Exact
composition/motion parity remains pending; never label all 17 visually complete.

Settings embeds location summary/add form, removes redundant route shortcuts,
adds explicit foreground GPS/manual coordinates and radius/named-area coverage.
Migration 20261223050506 applied once via existing CLI Management API connection.
Sixteen migrations/43 RLS tables; previous six-argument RPC retained. Hosted
rollback test covers geometry, exact fee, area normalization, retries/conflicts,
owner-only/cross-tenant isolation. Postflight zero fixture leftovers, zero missing
RLS or settings direct writes; anonymous Data API new RPC returns401/42501.
Security advisors unchanged: public.rls_auto_enable anon/authenticated definer
grants and paid leaked-password protection warning; no unrelated/paid changes.

Default DNS intermittently fails despite working network. Ignored task-only Node
DNS preload and API-only CONNECT relay use 1.1.1.1 while preserving hostname/TLS
verification and existing CLI auth; no OS DNS change or app backend was added.
Do not commit temporary relays/logs or print stored credentials/session details.
Read-only local Dart inspection reached AccountPhase.ready on Windows; no identity
or tokens emitted. No fresh Google consent/hardware passkey acceptance claimed.

Remaining independent product scope: authoritative licensed Egyptian medicine/
price evidence, full persistent customer checkout/favorites and complete order
processing. Preserve the existing verification/publication gates and scenario
data; never turn community candidates or synthetic prices into verified products.

Final delivery evidence follows; older auto-lock/3D notes below are historical.

### Final local/hosted delivery checks

- Analysis clean; full suite 196 pass / three opt-in live skips. Eight Node
  tests pass; SQL aggregate sync and formatting (112 Dart files) pass.
- Web release, Windows debug and Android debug APK build successfully. APK built
  only; no mobile installation/launch/test. iOS unsupported on this Windows host.
- Final Windows process3028 is visible/responding; read-only Dart inspection
  shows AccountPhase.ready with the saved account. No tokens/identity printed.
- Worker `a608dfb8-7ef8-420c-b5d9-d8813bef3b1a` deployed with --keep-vars after
  successful dry-run. URL https://pharmasuite.mtfooda.workers.dev.
- All 13 deployed HTTP/asset checks pass, including exact release bytes,
  public config, callback SPA, WebAuthn adapter and Android credential association.
- SHA256 Web main.dart.js:
  `bd837c727556a37f808216eb22002c6e701bfbe47c9d9336ea698f8cb5642a8e`;
  APK `5afde2e0795eec36a8ef419b91ef6d0d8b2f358a77f53816b1170752f6f4654a`;
  Windows kernel `abebd14ccd4defebf22828aceee2f1a5ed33e9ae02d2dcc539e5cbaf9589ad87`.
- Expected nonfatal build notices: plugin CupertinoIcons font reference, NuGet
  cached/download fallback and Wasm dry-run information. These did not fail builds.
- Source milestone `941d691` pushed normally to development/supabase-runtime;
  [Draft PR #1](https://github.com/MTFOODA/PharmaSuite/pull/1) created successfully
  using the existing GitHub authorization. No merge or protection bypass.
  [Source CI](https://github.com/MTFOODA/PharmaSuite/actions/runs/51374493875)
  was running when this delivery entry was written; inspect its actual conclusion.

## Session recovery, explicit biometrics and desktop OAuth — 2026-12-22 (latest)

Owner subsequently confirmed: biometric prompt appears, mobile account stays
saved, and Windows is fixed. New follow-up direction: keep a personal session
open across restarts (no automatic biometric lock); after explicit logout offer
password, linked Google, or an independently enrolled biometric/passkey sign-in.
The current local unlock cannot authenticate a revoked session. Investigating
the existing SDK's documented Supabase passkey support for this new requirement;
do not retain/replay a revoked refresh token or disguise lock as sign-out.

Continued from `3c989f9`; preserved the owner's .metadata and devtools_options.yaml.
The previous implementation mixed default Android secure storage and biometric
storage in the same namespace with different cipher settings. Removed the duplicate
biometric refresh-token vault; the SDK session remains in OS secure storage, and
local_auth explicitly requests fresh biometric-only verification on every unlock.
Cancellation does not query Auth or open protected routes. Enrollment belongs to
one user; password fallback is explicit. Startup/background still lock enrolled
sessions; ordinary loads, refresh events and Google cannot bypass that lock.
The UI now distinguishes a saved locked session from a signed-out account.

Native login/switch success awaits durable session persistence; OAuth/refresh
events persist before notifying account consumers. Both native storage callers
now share compatible options (backup migration, no automatic reset on error).
No Auth lifetime, RLS, password, Google secret or database setting was changed.
Account restoration has bounded waits and a retry state instead of endless loading.
Starting Google no longer silently signs out an existing locked account.

Windows now registers only io.pharmasuite.app under HKCU and forwards activation
to the existing app_links engine that owns the PKCE verifier. Real harmless-link
probe retained the original process. Read-only Dart debugger inspection showed
AccountPhase.ready before AND after graceful Windows close/reopen, without login
or printing identity/tokens. The reopened app remains visible and responding.
This verifies Windows session recovery, not Google account chooser/consent success.

Runtime header fills the width; workspace/back and actions share one horizontal
row. Compact labels/ellipsis retain full tooltips; RTL follows Directionality.
Language uses the recognizable translation glyph, removing the unrelated explorer
asset mapping. Existing Google transparency, theme controls and business flows stay.

Checks: clean analysis; full Flutter suite 189 pass / three opt-in live skips;
six Edge-handler tests pass. Regression coverage includes fresh/cancelled biometric
calls, wrong identity, durable-login ordering/restart/logout, timeout/retry, lock
fallback and horizontal customer headers at 320/390/1440 in both languages/themes.
Android debug, Windows debug and Web release builds passed. APK updated in place
on the attached phone and opened; current-process log showed initialization and
zero unhandled Flutter/Android errors. Physical prompt/cancel/relaunch acceptance
is awaiting the owner's test; do not equate mocks with hardware verification.

Cloudflare Worker published as `9a1c01b3-26c6-4c24-9d0d-c5e60fc2e522`;
all 16 HTTP/asset checks match the local build. Android APK SHA256:
56139997cf46c5f034c7ddff8c4987a57de7e9ae09232c8ccd4ffc238ed99cd5;
Web main.dart.js: b434fd98db8127c3726407a84593e7d4ba014f5ecd2d67411cf3f83e333171fa;
Windows kernel: d98e653800c3ab46716052f4e939c1e9be61b5b7ee8a0c4c11215b0e94517e7a.
No new app source changes after these builds (final additions were tests/docs).
Visual/hardware acceptance and Google chooser completion remain separate;
iOS still needs macOS. Prior turn's last test command was blocked by automatic
approval review usage quota; resumed successfully, no bypass was used.
Next: inspect owner feedback on actual biometric prompt and mobile reopen; if
Google still stalls, record whether before account selection or after callback.
Do not reset existing accounts, clear app data or expose native session contents.

## Direct main startup / missing catalog configuration — 2026-12-22 (latest)

Continued from `079b541`. Owner ran main directly and supplied the screenshot
"The catalog connection is not configured for this build." Confirmed current
Flutter run process lacked runtime defines, so prior main never initialized
Supabase and selected GreenCareApp's unconfigured shell. No Flutter/Android crash
in the app-specific log. MIUI vendor messages/skipped startup frames are separate;
no renderer/security setting was weakened to hide them. IDE/native capture host
and document sessions unavailable; use this actual process/log/screenshot evidence.

PublicRuntimeConfig loads already tracked config/runtime.public.json from the
Flutter asset bundle; default main always configures real Supabase/Auth. Explicit
complete compile-time override pairs win; partial pairs/unknown fields/secret-key
types are rejected without printing values. No privileged credential bundled.
Explicit debug preview flag returns isolated DemoPreviewApp before SDK startup.
Added root and frontend .vscode/launch.json (Debug/Profile, no pinned device).
Follow-up adds main-file CodeLens templates and web-port 8080 to match existing
localhost CORS; no hosted origin/auth expansion or test-wide launch template.
Gitignore exposes only these launch files. Preserve unrelated .metadata and new
user-created devtools_options.yaml; do not stage/reset them or editor settings.

Root/main smoke test updated from expecting the old failure page to actual account
login, with mocked platform stores/links and no Auth network. Tests use runAsync
for asset/platform initialization and clean SDK/platform overrides. Both ordinary
and explicit-preview startup pass. Analysis clean; full suite 177 pass/three skips.
Four config tests cover packaged default, overrides, partial pairs and nonpublic
inputs. Existing Web verifier now validates the delivered public JSON asset rather
than assuming the project URL must be a literal in the JavaScript bundle.

Plain no-define Web release built; plain `flutter run --debug --no-resident -d
windows -t lib/main.dart` succeeded (PID31072 responding/title PharmaSuite).
After physical USB reconnect, identical Android run succeeded, updated APK without
clearing data, PID16235; log explicitly shows Supabase init completed. Fresh error
log clear. An app-opening transition capture contained account login/optional
fingerprint rather than the missing-config page. Later capture occurred after
the owner switched to another app, so no stable app-only visual acceptance is
claimed. Private captures remain ignored in .temp; launcher/non-app pixels must
not be committed. Do not keep capturing/interacting with unrelated foreground apps.
Plain resident Edge run (web-port8080 only, no defines) also connected to the
debug service, started main and logged Supabase init completed; detached our
debugger afterward. This verifies Web initialization, not full Google consent or
authenticated workflows. iOS cannot be built/run on this Windows host.
Existing Worker version `18057bc2-98f9-4f63-8ff4-9045877f09a7` published preserving
vars. Initial immediate verification saw the old main.js during propagation;
repeat verification passed all 16 HTTP/asset byte checks, including public config.
Source milestone `2e5316a` pushed normally. [Remote CI](https://github.com/MTFOODA/PharmaSuite/actions/runs/51104230195)
**passed**, including formatting, analysis, Flutter/Edge tests, release Web and
SQL sync. Follow-up main-file templates/port8080 validate as JSON and keep the
selected platform; no further compiled app changes. No DB/schema/Auth,
DNS or paid changes; only public connection metadata is included in the asset.
Verified artifact SHA-256: Web main.js
`fa4395f64a75a03e113a7c6aaac810101c507c3e4df23a6b6ede27f5f8f81c2f`;
Android debug APK `e4a4f19a55cda61525dd650d003c22296cc70864d445b9d5777801cf2e3fb6be`;
Windows Dart kernel `a4ca73fe98f47792bef5992a4ec5455e5ad17999e587100dc8120e9cdae6af4e`.

## Transparent Google icon tile — 2026-12-22 (latest)

Continued from `ac66762`, preserving the unrelated .metadata edit. Owner requested
removing Google's visible white tile in both themes (or replacing artwork).
Selected the smaller change: shared PharmaIcon.google now renders the already
transparent official PNG directly with BoxFit.contain; removed white ColoredBox
and extra padding. Both login/link buttons use it. No new artwork, database,
OAuth/session, package or permissions change. Google presentation follows this
explicit owner request.

Analysis clean; the existing Google-button check now exercises light and dark
and passes. No full local suite repeated for this small reversible visual edit.
Web release, Android debug and Windows debug builds pass. Worker version
`f611654d-fb40-41a5-a88b-53cfedc66543` published with vars preserved; 15 HTTP/asset
byte checks pass. Windows PID 33320 is open/responding/titled PharmaSuite with
clear startup error log. Android APK ready; ADB has no connected device on two
checks, so the phone still has the prior APK. Do not claim installation.
Source milestone `0e7adf3` pushed normally to development/supabase-runtime;
[CI](https://github.com/MTFOODA/PharmaSuite/actions/runs/50982788723) is in progress,
not yet accepted. Follow-up docs record actual delivery without more app changes.
Web main.dart.js SHA-256: `40f5be75f715093dd50305b992b383b93615a832a7000ff83b719bb1392dec0c`.
APK SHA-256: `ed6d8234be295cdce93c922f61c4b35d0d138d216a48023f68ec8cd8eb0795b2`.
Direct live visual acceptance remains pending
because capture hosts are unavailable; do not infer it from widget checks.

## Persistent sessions and shared staff devices — 2026-12-22 (current)

Continued from `a1cbc9e`; preserve unrelated `.metadata` edit. Owner requests
dynamic theme icon, correct Google mark, persistent sign-in and quick staff
switching on shared devices. All implemented in the existing account runtime.

Native main uses SecureSessionStorage/OS secure store, Web retains SDK browser
storage. SDK persistence/refresh enabled; ordered save/delete; passwords never
persisted. AccountCubit restore honors biometric lock; vault unlock handles an
already refreshed current session. Successful switches clear prior enrollment.
Account generation invalidation and identity-keyed route subtrees prevent old
loads/pages/Cubits from restoring prior employee state. Initial-password/role
gates remain active. First upgrade may need login once because older native
versions kept ordinary sessions only in memory.

Top-bar Switch user -> same-pharmacy searchable directory -> selected password.
SupabaseAccountRepository calls account-login with tenant/target; Edge derives
actor via Auth /user, checks service-only authorization, verifies password with
Auth, matches target, rechecks membership and audits. Wrong password leaves old
session untouched. Success installs new session and revokes only the prior local
device session; no all-device logout, passwordless impersonation or staff token
collection. See docs/SHARED_DEVICE_ACCOUNTS.md for precise limits and user steps.

Migration `20261222051131_staff_switch_directory.sql` **already applied** after
preflight/dry-run; do not recreate/reapply. Four functions only, invoker wrappers,
safe private bodies, service-only authorizer. Combined artifact synchronized to
15 migrations. account-login deployed with --use-api, no Docker. Hosted rollback
test passed with isolated pharmacies/memberships; no Auth mutation/password test
of real users. Postflight: zero fixtures/missing RLS/exposed definer bodies/anon
switch grants; authenticated cannot call authorizer. Live unauthenticated Edge
and RPC denial pass. Security advisors show only the three known unrelated
public-function/Auth warnings; no paid or unrelated setting changed.

PharmaThemeIcon adopted at all theme toggles (3D sun/moon, reduced motion).
PharmaIcon.google uses official unchanged G on white in both provider actions;
source/hash in docs/SHARED_DEVICE_ACCOUNTS.md. No new Flutter dependency.
Analysis clean; 173 Flutter tests pass / three live skips; six Node Edge tests
pass. New CI step runs Edge tests without secrets. Four fictional bilingual/theme
picker renders saved. Web release/Android debug/Windows debug builds pass.
Existing Windows process closed gracefully for rebuild, then final process 17360
opened/responding with title PharmaSuite. Phone install -r succeeded, PID 32699 foregrounded (start intent delivered
to top activity; not a measured cold start). No data clearing or sign-in/password
test on real accounts. Final Worker version `2da7aacc-1a13-48b4-b34e-fe820bddc922`
published with --keep-vars; 15 deployed HTTP/asset byte checks pass. No purchases
or DNS changes. Both native startup error logs clear; apps left open.
Source milestone `b9d2478` pushed normally; [remote CI](https://github.com/MTFOODA/PharmaSuite/actions/runs/50981206960)
**passed**, including format, analysis, Flutter tests, six Edge tests, release Web
and SQL artifact sync (GitHub connector unavailable; public REST read works). Final packaging
matches that source milestone, including a defensive mounted check if Auth
navigation disposes the switch dialog. 22 focused account/SDK tests and clean
analysis pass after that review; hashes are in the account visual report. Signed-in hardware
switching, biometric and Google consent acceptance remain pending. Follow-up
documentation commit records final hashes/deployment/CI without more app changes.


## Compact dashboard, complete lists and shared 3D icons — 2026-12-22 (current)

Continued from `d830bcb` and preserved all work, including the unrelated pre-existing
`.metadata` edit. Owner asks two phone/mobile-web KPI cards per row, three preview
alerts/orders, full searchable/filterable See more destinations and 3D icons.

Implemented in real authenticated operations routes. Dashboard uses two columns
below 1000px content width, compact padding/labels and scale-down amounts; previews
take three. `/orders` and `/alerts` now use WorkspaceRecordsPage/RecordsCubit and
SupabaseOperationsRepository's protected `workspace_records`, with server total,
30-row pages, bilingual receipt/product/SKU search and contextual filters. Stale
responses are discarded. Receipt rendering reuses existing immutable snapshots.

Migration `20261221173659_searchable_workspace_lists.sql` **already applied** after
inspection/dry-run: do not recreate/reapply it. Private role-checked body plus
invoker wrapper, safe search_path, no anonymous execution. Combined artifact has
14 migrations. Rollback test created 65 isolated orders/alerts then rolled back;
full total, 30/30/5 paging, Arabic/status/demo filters, invalid arguments and
cross-tenant denial passed. Read-only postflight confirms zero fixture products,
missing RLS, exposed definer bodies and anonymous list-function grants.
Security advisors report only the previously recorded unrelated public function
grants (two warnings) and disabled paid leaked-password protection; no new
greencare security warning. Those objects/settings were not modified.

PharmaIcon replaces all direct application-owned Icon calls; local 3dicons v1
CC0 artwork is pinned with license/hash provenance, 31 PNGs/2,379,940 bytes.
Supported concepts use rendered assets, precision controls use extruded glyphs;
high contrast keeps original glyphs. No runtime 3D package/network dependency.
Use this component for future pages; see docs/PHARMA_3D_ICONS.md.

Final analysis clean, full suite **159 pass/three opt-in live skips**; focused
capture suite 23 pass, including all phone/tablet/desktop bilingual/theme metrics
and bilingual See more/search/filter behavior. Sixteen labelled PNGs saved.
Web release, Android debug and Windows debug builds pass with existing public
configuration. Phone reconnected: install -r succeeded and app cold start ~2.64s,
PID 16547, fresh app-only error log empty. Windows PID 51948 responding with title
PharmaSuite/nonzero window handle, no startup errors; both apps left open.
No data cleared or account/password used/reset. iOS still requires macOS.

Worker `pharmasuite` deployed preserving vars, version
`3ff598c6-df14-4ada-a653-58a01d999a8e`; 12 HTTP/asset checks pass, including new
3D asset bytes and list RPC in the public bundle. No DNS/purchases. Existing
source milestone d830bcb CI run 50858363725 passed. Source milestone `8d27038`
also passed remote CI (format, analysis, tests, release Web and SQL sync):
https://github.com/MTFOODA/PharmaSuite/actions/runs/50976948973.
Normal development-branch push succeeded; the follow-up documentation commit
records delivery/CI evidence without further application changes. A public-key-only live Data API probe
also confirms the new list RPC is available and denies anonymous execution
with HTTP401/Postgres42501; no sign-in or tenant records used. Prior PR creation
403 remains documented; no protections bypassed or automatic main merge.
Visual evidence folder: docs/visual-verification/compact-2026-12-21; PNGs are
labelled widget-test fixtures, not live acceptance. No Figma/browser or hardware
animation parity claim. Do not upload unrelated full-device overlay captures.


## Physical Android and native Windows build/launch — 2026-12-21 (latest)

Owner requested install/open Android and build/open Windows. Both are complete
as native debug builds with existing public Supabase configuration. Android
ARM64 physical phone/API37: `adb install -r` succeeded without clearing data;
app cold start succeeded (~1.84s), new PID 6874 remained resumed. Initial native
run exposed Impeller inherited-opacity validation errors. Android entrances now
translate without alpha inheritance, and Android page transitions keep slide
without fading a glass subtree; other platforms keep fade-through. Impeller stays
enabled; reduced motion behavior preserved. Fresh app error logs are clean.

Windows initial plugin symlink failure is handled with local ignored NTFS
junctions via `scripts/prepare_windows_plugins.ps1`; no Developer Mode/registry
change. Owner explicitly approved missing Visual Studio components and confirmed
Administrator flow: C++ desktop/CMake then ATL installed from signed Microsoft
installer, no force-close/reboot. Build then exposed local_auth_windows 2.0.2's
MSVC14.52 coroutine deprecation. A narrow target-only compile definition resolves
it; remove shim after upstream moves to standard coroutines. Never patch pub cache.

Final Windows debug build succeeded. Native process 48960 is alive/responding
with title PharmaSuite and nonzero window handle; startup error matches zero.
Left open. Executable: `frontend/greencare/build/windows/x64/runner/Debug/greencare.exe`
(keep adjacent DLLs/data). APK: `frontend/greencare/build/app/outputs/flutter-apk/app-debug.apk`.
Analysis clean; 136 tests pass / three opt-in live skips, plus focused 12 glass/
account checks. No database/Auth/RLS changes or account sign-ins/password tests.

Actual login render was inspected on phone, but floating unrelated video appears
in full-screen captures; private images are ignored in `.temp`, not committed.
Phone blocks shell touch injection with INJECT_EVENTS; do not weaken its security.
Manual language/theme smoke-test question remains unanswered. Desktop screenshot
host unavailable, so no direct desktop visual acceptance claim. Device biometrics,
Google consent, authenticated workflows, signing/packaging remain pending.
Preserve the pre-existing `.metadata` edit outside this milestone. See
`docs/visual-verification/native-2026-12-21/README.md` for hashes and precise limits.

## Live workspace and two-pharmacy scenarios — 2026-12-21 (authoritative)

Current batch adds `features/operations`: typed money/operations contracts,
Supabase repositories, Cubits, dashboard/revenue chart, POS, orders/receipt dialog,
alerts/reports and persistent owner settings. Existing account runtime connects
these routes and shared navigation. POS is server-validated, atomic, FEFO and
idempotent; unknown response retains request/payload, stale quotes recalculate
and require explicit re-confirmation. Genuine medicines remain blocked from POS
until verified dispensing review; demo items are never falsely published.

Added inventory transfer contract/repository/dialog and protected RPC; quantity
conservation verified. Added SKU/demo/balance ID projection and error handling.
Shelves now load every page beyond 100 and normalize Arabic trade ordering.
Source uses shared glass components/motion; library versions rechecked, no new
animation engines. Source analysis/final build evidence follows below.

Applied migrations `20261221050402`, `20261221051515`, `20261221052840` after individual
dry-runs. New exposed functions are invoker wrappers; private implementations
derive identity and enforce tenant/role checks with empty search paths. The second
migration aligns revenue/receipt scope with order roles and adds owner settings;
the third permanently prohibits publishing demo inventory.
Do not edit/recreate these applied migrations. Combined SQL artifact must remain
in sync. `supabase/tests/operations_development.sql` passes and rolls back all
isolated fixture records; no new Auth identity required.

`scripts/seed_pharmacy_scenarios.mjs` has read-only, `--validate` (Hussam-only,
all writes rolled back, no Auth call) and `--apply` modes. Validation succeeded
with 130 products (100 community identities + 30 generic care/supply), 520
batches/balances, 260 occupied positions and five demo orders. Double execution
within that transaction stayed idempotent. Following explicit approval with a
real mailbox, `--apply` populated both named pharmacies: each has 130 products,
520 batches/balances, 260 occupied drawer positions, two locations, three suppliers
and 12 synthetic purchase invoices. Owner `hussam` and its password are preserved.

The fake-email proposal was initially rejected before execution. Owner later
explicitly supplied a real email and authorized creation/seeding. New `elshaab`
has owner membership only in El-Shaab (`887e0c3b-7d8e-4ee2-8e1b-02fff60b6507`),
no platform-admin rights. Its first-password requirement remains active. Initial
seed attempt correctly hit that gate at owner-level receiving and rolled back
all application seed records; provisioning remained idempotently complete. The
approved maintenance import now records initial receipts/movements to existing
platform admin, without clearing the new owner's gate or changing any RLS.
Synthetic sale RPCs run only for an activated owner. Hussam has six demo orders;
El-Shaab has zero until first password change. Re-running `--apply` skips complete
scenarios without new accounts/inventory/orders. Do not bootstrap/reset owners.

Seed uses existing secure account reserve/find/finish and Auth Admin provisioning,
random temporary password encrypted by Windows DPAPI only in ignored `.temp`.
No password in arguments/source/logs. All products tagged `ps-training-20261221-v1`
remain unverified/draft, medicine compliance pending. Real storefront remains
empty until legitimate verified publication; never bypass those checks for demo.
Read `PHARMACY_DEMO_SCENARIOS.md` for counts, provenance, commands and limitations.
Actual new-owner username login, Auth `/user`, single-tenant account context and
denial of protected new RPCs before initial password change passed. Test session
alone was signed out; no password/token logged or persisted. Hosted cross-tenant
reads/RPC denial, Arabic/SKU searches, location assignment and movement-ledger
reconciliation pass both directions. Concurrent approved DEMO POS requests yield
one successful sale/one stock rejection, with exact remaining quantity. Test uses
fixed request keys to avoid another sale on rerun (`--concurrency` is explicit).
135 tests pass / three live skips; final analysis/Web release/Android debug builds
pass. Latest mobile live navigation uses four primary destinations plus More;
standalone fallback clamps missing sections safely. A failed interactive receipt
test exposed this assertion and now passes with the full suite. Final capture/
deploy/CI follows. An unrelated `.metadata` change is preserved for review rather
than silently discarded/staged. Visual
hosts remain unavailable; actual paired live screenshots/recordings still pending.

Release: existing Worker version `7e41ba3e-803c-410f-b606-0dff6449aa24`
published at https://pharmasuite.mtfooda.workers.dev with `--keep-vars` after dry-run.
Final source is clean under analysis; 135 full-suite tests pass / three live skips,
plus 34 focused gallery checks after removing only the test debug banner. Final
Web/Android builds pass. All 92 tracked Dart files pass the exact CI formatter;
combined SQL artifact matches all 13 migrations. The nine deployed HTTP/byte checks
also verify presence of new operational integration names in the JS bundle.
No credentials or `.temp` artifacts were staged. Implementation `51ac325` is
pushed to `development/supabase-runtime`; remote
[CI run 50840022732](https://github.com/MTFOODA/PharmaSuite/actions/runs/50840022732)
passed all formatting, analysis, tests, Web build and SQL artifact checks. Nine
deployed HTTP/asset checks passed with exact release bytes. Prior PR connector
403 is unchanged; updated draft/comparison is available without bypassing main.
Next user acceptance: copy the local encrypted initial credential as documented,
sign in `elshaab`, change it, then use training mode in POS. Do not test/reset
that initial credential again after the owner may have changed it. Remaining
implementation: full customer checkout, verified medicine dispensing/review,
complete order processing and authoritative catalog access; remaining visual
acceptance: live Figma/browser/device comparison and hardware motion profiling.

## Approved Light/Dark glass redesign — 2026-12-20 (authoritative)

Owner supplied two new background/dashboard references while the customer/dark/
logo batch was still uncommitted. These now govern the visual system. Preserved
all that work, including `/shop` account-preserving customer view and logo v2;
no reset/history rewrite or feature removal. Shared `PharmaVisuals` and nine
components live in `app/pharma_design.dart`; all three app roots use the same
background/frame. ColorScheme/native themes and 15 presentation-module wrapper
adoptions cover the 17 existing destinations and real account/admin forms.
Colors remain centralized, with slate/graphite/emerald dark and icy light art.

`animations: 3.0.0` is the only selected package after current API research;
keep it and Supabase's existing pin/lockfile. Motion tokens moved to
`pharma_motion_tokens.dart`, re-exported from the previous motion library to
preserve imports. Official fade-through transitions, bounded stagger/hover/press,
shared dialog backdrop and accessible skeletons are integrated. Background
artwork is newly generated, decorative, excluded from semantics and visible
through translucent surfaces; it is not catalog product data. PNGs and prompts
are documented in `PHARMA_GLASS_DESIGN.md`. Both theme images are prefetched;
decoded dimensions are bounded. Do not put opacity outside backdrop-filter cards.

Analysis clean, 101 tests pass / three live skips. Existing 17-route navigation,
forms and business adapter checks remain. New tests cover ThemeExtension lerp,
nested-filter count and static high-contrast/reduced-motion loading. All 34
before/after desktop captures and 12 responsive customer counterparts are widget
renders with original preview/test data. Explicitly await image decoding before
capture; pumpAndSettle alone captured blank artwork initially. The glass frame
originally clipped the mobile More sheet: fixed with an inner MediaQuery size
and zero mobile frame inset. Sidebar test scrolling now handles lazy last items.

Windows build attempted: blocked by plugin symlink support/Developer Mode; do
not claim a Windows binary or change OS settings without authorization. iOS needs
a macOS host. Final Web release and Android debug builds passed after the
prefetch refinement; clean analysis and 101 tests were run on that source.
Published existing Worker version `e50e1995-dfba-4b3b-85c0-9258477213cf`
at https://pharmasuite.mtfooda.workers.dev using `--keep-vars`; dry-run passed,
no new infrastructure or DNS changes. Nine deployed HTTP/asset checks pass:
index, bootstrap, JS, manifest, logo, icon, both backgrounds and SPA callback;
release bytes match the local build. Exact CI format check: 82 files, zero changes.
No SQL migration, protected live write,
Auth bootstrap or account password test in this presentation batch. Implementation
commit `d6419fb` is pushed to `development/supabase-runtime`. Remote
[CI run 50678876533](https://github.com/MTFOODA/PharmaSuite/actions/runs/50678876533)
passed formatting, analysis, all tests, Web build and SQL artifact synchronization.
PR connector remains unavailable (earlier 403); the updated draft and normal
branch comparison remain available without changing protections. Keep exact live browser/reference and
device motion acceptance separate; current browser/native capture hosts absent.

## Customer-mode / dark palette / logo follow-up — 2026-12-20

Continued from `eb1d2ca`, preserving `fadf64d` and `8083616`. The current owner
request is admin customer-view access plus dark-mode/motion/logo refinement.
An optional preference question about customer versus owner/staff simulation
has not been answered; implemented the customer interpretation with explicit
return navigation. No staff impersonation/privilege changes were added.

`features/storefront` adds a Clean Architecture repository/domain/Cubit/page.
Account home opens `/shop`; the shell returns to the existing workspace and
keeps its real identity. Initial-password and locked/signed-out route gates still
apply. Reads use existing `browse_storefront_products`, not raw products with
purchase costs, and existing pharmacy-name RLS. The shop has server search,
40-row pagination, details, server-derived regular/effective EGP offer prices
and visit-only favorites. No demo shopping/orders/payment are exposed in release.
Public pharmacy discovery, persistent favorites and checkout remain unfinished.
Empty live inventory/catalog is not replaced by fixtures. No SQL/schema changes.

Neutral charcoal dark surfaces replace the all-green canvas/cards; emerald
accents remain. Account-security header now groups icon/title/help consistently.
Central motion is 140ms feedback / 240ms routes / 280ms expansion, easeOutQuart,
1.2% route slide and 2px hover lift; reduced motion removes movement. Timing is
provisional visual tuning. New imagegen-edited transparent 3D logo v2 has broader
forms/tighter padding; original source is preserved. Shared Image.asset decoding
uses display density. Native/Web/Windows icons regenerated; corrected the icon
generator's unrelated Xcode boolean substitution again. Never retain that change.

Clean analysis, 94 local tests pass / three opt-in live skips, 24 final focused
checks pass. Twelve font-loaded customer widget renders include every viewport,
language and theme; they contain explicitly fictional test products, not seeded
live records or paired Figma screenshots. Capture resets scroll to show the full
header. Direct browser/native availability was checked once: browser host absent,
native pipe error 2. Live visual and device/motion acceptance stays pending.
Web/Android/deployment/CI final evidence follows when complete. Do not rerun
admin bootstrap/login tests with the old initial password: the owner may already
have changed it. Google redirect mismatch shown by the owner included `?utm_...`
in the Google Console callback; instructed exact bare Supabase callback instead.

## PharmaSuite runtime takeover — 2026-12-20 (authoritative)

Owner explicitly authorized authentication and deployment, superseding older
deferral. Product/repository: **PharmaSuite**, origin
`https://github.com/MTFOODA/PharmaSuite.git`, same existing repository/history,
branch `development/supabase-runtime`. Existing Cloudflare Worker: `pharmasuite`.
No main/force push or paid infrastructure. Branding/icon assets and reusable
wordmark are in Flutter; exact asset/specification is in `PHARMASUITE_BRAND.md`.

The existing Supabase project now has ten matching local/hosted migrations and
43 RLS application tables. Added `20261219185648_accounts_business_runtime`,
`20261219190105_pharmacy_operations`, `20261220052253_business_workflows` only.
Private elevated bodies / exposed invoker wrappers remain. All financial values
are exact; purchasing is atomic and idempotent with immutable ledger records.
Tables cover the wider business model, but checkout/POS/transfer/order workflows
are not implemented merely by creating those tables. Do not recreate the schema.

Both Edge Functions are deployed: `account-login` and `account-admin`.
`verify_jwt=false` delegates JWT verification to the handler's `/auth/v1/user`
check for every protected action (necessary with current asymmetric Auth keys).
Service RPCs cannot be executed by authenticated/anon clients. Actor and roles
never come from user_metadata or a client admin checkbox. Owner can provision
only pharmacist/cashier/warehouse in their own pharmacy; platform admin provisions
a new pharmacy/owner together. Request IDs are actor/payload-bound and replayable.

The actual requested `fooda` account exists, active platform-admin membership,
initial password change required. Do not rerun `bootstrap_admin.mjs --provision`
or change its password in tests. Its chosen password is not in repository/docs.
Supabase Auth owns password hashing. `verify_live_accounts.mjs` passed 13 hosted
checks without changing that password; the initial gate makes is_platform_admin
false until the owner changes it. Wrong old password is rejected, and the service
completion RPC is not available directly to the client. Successful password change
and Google/device acceptance must still be checked separately; do not infer them
from a negative test. Email confirmations disabled + public signup disabled;
Admin creation uses email_confirm=true. Google credentials/nonce settings preserved.

Real runtime: `AccountRuntimeApp` instead of old development-token entry. Includes
login, mandatory account security, platform administration, owner staff management,
pharmacy overview/create location and real inventory/catalog/suppliers/shelves
repositories. Role/tenant selection is re-derived from account_context, never
trusted from a route's DevSession extra. Local preview remains debug-only.
Android stores an encrypted biometric-gated refresh token, not an account password;
locks on background, ignores refresh events while locked and validates server
identity when unlocking. Native SDK session persistence is disabled; Web uses
the SDK's normal persistence. Google PKCE callback/deep links are configured.

Verification: clean analysis, 77 local tests pass / three live skips, release Web
and Wrangler dry-run pass. SQL workflow test created three tagged Auth identities,
used BEGIN/ROLLBACK for tenant fixtures, checked receiving+retry/conflict, hierarchy,
tenant isolation, cashier cost masking and owner provisioning scope, then deleted
only those identities. Postflight: zero test records, zero tables without RLS,
zero exposed app definer bodies. Both table policy/grant checks and advisor review
completed. Pre-existing public function advisory is outside authorized schema;
service-only tables without client policies intentionally deny all client access.
Supabase MCP project calls lack permission; the existing authenticated official
CLI was used. No Docker/local database. The combined artifact matches ten files.

Temporary review usage-limit rejection was not bypassed; retried after its stated
time. Browser/native hosts are still unavailable, so paired Figma screenshots,
animation acceptance and all-screen visual completion are pending. The earlier
17-screen checklist remains authoritative about visual gaps. Native Android
biometrics, Google consent/callback, Windows and iOS hardware/build acceptance are
not claimed. Catalog still has 1,000 unverified community candidates, not verified
Egyptian pharmaceuticals. Finish transaction RPCs + client integration and genuine
catalog evidence after account/deployment acceptance. Keep all limitations visible.

Deployment instructions and Google-console callback steps:
`PHARMASUITE_DEPLOYMENT.md`. Final deployment, Android build and Git/CI evidence
will be recorded in the release entry below. Do not confuse a manual Worker
deployment with updating Cloudflare's separately stored Git build settings.

### Release delivery evidence

Final code/config checkpoint: `8083616`, pushed normally after `fadf64d`.
Remote [CI run 50645351819](https://github.com/MTFOODA/PharmaSuite/actions/runs/50645351819)
also completed **successfully**, including formatting, analysis, tests, release
Web and SQL artifact verification. Working tree was clean after the code push.
The subsequent handover/status update changes documentation only; no additional
Flutter/SQL build is warranted. The Worker still serves the verified release
bytes after both pushes. PR remains uncreated because the connector returned 403.

Code milestone `fadf64d` is pushed and matches the remote development branch.
The new PR attempt against `MTFOODA/PharmaSuite` again returned integration 403;
no PR was created. The reviewable draft/compare link is updated. GitHub Actions
run [50644780265](https://github.com/MTFOODA/PharmaSuite/actions/runs/50644780265)
completed successfully: format, analysis, all tests, release Web and synchronized
SQL checks passed. The subsequent native/config/documentation follow-up changes
no Dart or SQL; its Android debug build also passes.

Native follow-up adds AppCompat biometric-dialog themes and gives callback
ownership to Supabase/app_links (disables Flutter's competing native deep-link
handler). Final Android debug rebuild passes after these changes. iOS plist
is configured but cannot be compiled on this Windows host. Shell build script
uses LF via .gitattributes. A read-only OAuth initiation request returned Google's
expected host and the Supabase callback; no consent/client-secret exchange was
completed. The 13 hosted account checks were rerun successfully after deployment.

Cloudflare deployment succeeded (Wrangler exit 0), existing `pharmasuite` Worker,
version `f2e5199d-29fe-43c1-9ff5-2b80b07b98ff`, URL
https://pharmasuite.mtfooda.workers.dev. Seven HTTP checks passed; deployed release
assets exactly match local hashes and the SPA callback returns the app. Real
Android debug APK also built successfully with the new icon/runtime. App launch,
Google consent and device unlock are still unverified because visual/device
tools are unavailable. The icon generator changed an unrelated Xcode boolean
to AppIcon; corrected back to YES before Git delivery, leaving icon names intact.

For Cloudflare continuous Git builds, the pinned package/lockfile and
`scripts/build_cloudflare.sh` are ready. Build settings live in Cloudflare,
not wrangler.jsonc; dashboard configuration has not been updated. Existing
production-branch integration may still fail or publish older main content until
configured to the intended development branch/commands. Do not merge main just
to work around that. Google Console's supplied screenshot has no redirect URI;
owner must add the documented Supabase callback and perform consent. Password
changes must be tested by the owner or a disposable identity, never resetting
fooda in an automated test. Keep initial passwords out of handover/logs.

## Smart Shelves / shared motion follow-up — 2026-12-19 (authoritative)

Prior pricing milestone is pushed as `cb56571`; final pricing Web/Android builds
passed. Its remote run `50487739520` failed the format step in
`preview_pricing_repository.dart` and `pricing_workspace_cubit.dart` after
documentation comments were added. Both are fixed in code checkpoint `eda84d0`,
pushed on the same branch. Remote run `50522323994` is verified **success**:
format, analyze, tests, release Web and SQL artifact checks all passed.

- New `features/shelves` domain/Cubit/presentation consumes the existing
  inventory interface and an injected StorageLayoutRepository. Only an explicit
  local preview implementation is supplied. It seeds named cabinets/shelves/
  drawers for the two fictional locations; no hierarchy inferred from arbitrary
  inventory labels, no live storage write/stock movement/assignment endpoint.
- Preview supports product/name/code/classification search, reveal/open/location
  highlight, breadcrumbs, cabinet and drawer expansion, add and rename/classify.
  Node identity/code/parent/kind remain immutable when renamed; creation validates
  parent kind and location and duplicate codes. Names survive management route
  changes until preview exit. Loaded inventory remains capped at the existing
  preview page (notice shown). Do not treat this as full live warehouse support.
- `GreenCareMotion` centralizes provisional durations/curves, directional route
  transitions, dialog styles across eight presentation modules, theme/tab/sidebar
  transitions and hover/selection/expansion. Navigation collapse preference lives
  at app scope. Reduced motion removes AnimatedSize rather than setting only a
  zero duration (the latter produced a real layout mutation in tests).
- Consolidated visual attempt: browser access host unavailable, native Computer
  Use pipe unavailable (os error 2), web reference retrieval failed. No paired
  captures or recordings, no latest-design acceptance. Twelve font-loaded widget
  renders and all-screen pending checklist are under `docs/visual-verification/`;
  these are not screenshots of the live Flutter browser or Figma. Actual motion
  timings, hover/scroll fidelity and device performance still require observation.
- Analysis clean; full suite 70 pass / three opt-in live skips; final 16 focused
  tests pass after the last selection/font refinement. Web/Android debug builds
  pass; Windows attempt stopped at plugin symlink/Developer Mode support (no
  settings changed), iOS unavailable on this Windows host. Exact CI format
  command passed all 62 tracked Dart files with zero changes. Seven migrations and
  RLS remain unchanged. Authentication is still deferred.
- GitHub PR creation through the connector returned 403 (integration permission);
  no PR exists from that attempt. `gh` CLI was not available. The ready-to-review
  description and branch comparison link are in `docs/PULL_REQUEST_DRAFT.md`.
  This final handover update changes documentation only. Continue branch
  pushes normally; do not alter app permissions, main or protections to bypass it.
- Next: restore direct visual tools and compare the exact current Figma states,
  then finish remaining screens/secondary interactions using observed evidence.
  Keep latest visual fidelity separate from tested local behavior and live data.

## Pricing workbench follow-up — 2026-12-19 (authoritative)

Continued from `ba35960`/`39641f2`, preserving the existing pricing architecture
and seven migrations. Remote CI for `39641f2` passed (run `50422716697`).

- Catalog now opens a shared responsive prices/offers workbench. It loads
  pharmacy/product-scoped evidence, package description, offers and recent audit
  entries through existing RLS. Mutations reuse `set_pharmacy_price` and
  `save_product_offer`, with exact decimal strings, actor-derived identity and
  a UUID request key retained for retry. No client review approval or RLS change.
- Added regular-price editor, reviewed official-price application, fixed/percent
  discount preview, Cairo wall-clock inputs, edit/cancel confirmation and history.
  UTC schedules require explicit Cairo re-entry when editing; existing expiry
  also requires confirmation, preventing accidental loss of its bound. Enabled
  is distinguished from currently effective. Server quote remains authoritative.
- Separate preview pricing repository persists management edits across routes;
  exiting preview discards them. Scheduled sample offers are not evaluated by
  the device timezone. Only immediate undated sample offers are shown as active
  in management. Customer/shop/cart/POS state is still separate, not live pricing.
- Shared bilingual review-state badges and management filters now distinguish
  pending/rejected/restricted from unverified. The audited pharmacist approval
  workflow and verified catalog expansion are still incomplete. Coverage remains
  1,000 unverified community medicine candidates plus the prior beauty references.
- Actual failures fixed: HTTP test responses lacked their originating request;
  scroll tests needed explicit content viewport/reveal; regular-price dialog
  disposed its controller before the closing route animation. Controller lifetime
  now belongs to the dialog State. Full regression: analysis clean, 54 pass,
  three opt-in live skips. SQL combined artifact verified against seven unchanged
  migrations using the script's read-only comparison because local execution
  policy prevented invoking the script. Android debug passed after regenerating
  the latest localization getters; its first attempt preceded regeneration and
  failed. Web debug final rebuild passed. Windows/iOS not rerun.
- No hosted writes, Auth changes, infra purchases, deployment, main push or force
  push. The earlier proposed CLI read/new-migration command did not execute after
  automatic approval review hit a usage limit; no alternative hosted write used.
- Next: finish remaining audited visual/secondary workflows, obtain a permitted
  genuine staff identity for positive RPC/concurrency tests, provision verified
  price/catalog evidence, connect quote/repricing/stock to real checkout/POS and
  immutable order lines. Final authentication UI stays deferred. Do not report
  live mutation or all-screen Figma parity based on local tests.

Older sections below describe prior checkpoints.

## Latest batch — 2026-12-19 (authoritative)

Code milestone `ba35960` is committed and pushed to
`development/supabase-runtime`; prior `01ba9d2` and inherited work were preserved.
The worktree was clean after the push. GitHub Actions run `50422652519` was
in progress at the final check; do not claim remote CI success yet. The prior
`01ba9d2` workflow run succeeded. No main-branch push or force push occurred.

- Resumed branch `development/supabase-runtime` at `01ba9d2` with six uncommitted
  visual files. Preserved them. Reproduced prior exit 1: formatting and analysis
  passed; tests failed on customer sidebar logo overflow and offscreen supplier
  interactions. Fixed logo bounds and settled scroll positioning in tests.
- Shared approved fonts are bundled locally (Manrope/DM Sans/Noto Sans Arabic),
  with OFL licenses. Retained dashboard/customer/supplier reconstruction. All
  17 preview routes exist but visual parity and many interactions remain partial.
  CUA browser host/native pipe unavailable; direct Figma web retrieval failed.
  No new screenshot or visual parity acceptance is claimed.
- EgyptianReferenceRepository is registered in runtime DI: choose Medicine and
  submit name/ingredient/barcode. Public eg-drugs API verified with live results;
  current LICENSE-DATA permits CC BY 4.0 reuse. Records stay unverified, with
  attribution, conservative throttling/coalescing/5-minute 32-page cache. No
  clinical descriptions, manufacturing-origin inference or official prices.
- `sync_egyptian_catalog.ps1` synchronized 1,000 candidates at pinned revision
  `64660b26950a13289d43107a42e4b075bbb73be5`. Raw source claims are isolated from
  verified clinical and pharmacy fields. No stock/price overwrite or public
  medicine-policy relaxation. Duplicate identity uses provider+external ID.
- Added/applied `20261219004950`, `20261219005209`, `20261219005635`,
  `20261219005852`: EGP reviews/offers/audit/idempotency, consistent quote,
  candidate provenance and private privileged RPC bodies/public invoker wrappers.
  Seven migrations total; 15/15 tables have RLS; exposed definer count zero.
  Both catalog/pricing rolled-back SQL suites pass. No Auth changes, paid
  resources, schema reset or unrelated-record deletion.
- Shared exact-money model, strikethrough price component and non-medicine
  management-preview offer editor added. Preview cart offer calculations and
  immutable unit-price snapshots tested. These are not live sale/order writes;
  management and customer preview offer state is not yet shared. Server offer
  scheduling uses Cairo timestamps, conflicts are serialized by product locks,
  request reuse is actor/payload-bound, audit is append-only, medicines locked
  to regulatory review and fixed official price; medicine offers denied.
- Final checks: analysis clean; all 45 local tests pass (three live tests skip
  in the default suite); all three opt-in live catalog tests passed separately;
  debug preview Web/Android builds passed. Final management-only offer UI was
  checked with analysis and the full suite. Security advisors retain only the
  unrelated pre-existing public.rls_auto_enable grants. SQL artifact synchronized.
- Exact next tasks: (1) finish desktop/tablet/mobile/RTL/dark visual comparison
  when CUA is available, then remaining screen/dialog reconstruction; (2) obtain
  a permitted genuine Auth test identity for positive pricing/overlap/idempotency
  and concurrency tests; (3) finish full offer scheduling/live staff editor,
  checkout/POS revalidation and immutable real order snapshots. No final login
  or OAuth UI. Do not treat community claims as EDA registration or prices.
- See PRICING_ARCHITECTURE.md, CATALOG_PROVIDERS.md and the retained 17-screen
  checklist for specific gaps. Prior sections below are historical.

## Current development runtime checkpoint — authoritative

### UI-REBUILD-001 — 2026-12-19, in progress

- From `39b05a6`, expanded Reports, Staff, Settings and customer Shop, Cart,
  checkout, My Orders and Profile with isolated fictional interactions. Staff
  and settings state lasts until preview exit; customer cart, orders and
  profile are discarded on exit or switching experiences. No real payment,
  order, account, permission, delivery or inventory write is performed.
- `flutter gen-l10n`, `flutter analyze`, 41 tests and debug Web build passed;
  two live tests skipped without runtime defines. Desktop Web cart was inspected
  with a fictional item and correct totals; mobile screenshot clipped and
  public catalog was unconfigured. No visual parity is claimed. Continue
  reconstructing the partial screens and missing interactions against the
  reference, then verify desktop/mobile; the 17-screen checklist remains
  partial. Do not treat demo checkout as an authorized integration.

- Bulk preview from `f71587a` adds routes for Smart Shelves, Stock Alerts,
  Reports, Staff and Settings, plus a customer shell covering Shop, Categories,
  Favorites, Cart, My Orders and Profile. Shelf and alert displays use only the
  first 100 fictional inventory rows; alert comparisons are per row, not
  production aggregate alerts. Customer Shop uses the existing public catalog
  repository and offers local favorites and product details; Cart, My Orders
  and Profile explicitly describe unavailable authorized functionality.
- `flutter gen-l10n`, `flutter analyze`, 39 tests and the debug Web build
  passed; two live tests skipped. Widget tests visited all 17 destinations and
  exercised customer favorites and narrow Arabic navigation. A debug browser
  showed desktop shelves and customer Shop without public catalog defines;
  the requested 390-pixel capture was clipped. This is coverage,
  not completion: reference typography/assets, full responsive visual parity,
  many dialogs, checkout, stock/staff operations and protected runtime
  integration remain missing. No production transactions or RLS changes.
- Next: compare actual desktop/mobile UI against Figma, reconstruct incomplete
  screen compositions and dialogs, and connect only authorized repositories.
  Keep the public catalog distinct from an actual storefront. See the updated
  screen checklist for per-screen gaps.

- From `6a5a0a0`, added preview-only POS and Orders routes, five-item mobile
  navigation and dashboard links. POS searches isolated inventory and holds a
  quantity-limited in-memory basket while navigating; exit disposes it. Orders
  use anonymous fictional examples with status filtering and a detail dialog.
  Purchases, payments, receipts, clinical approvals and order processing remain
  unavailable; no hosted data or Supabase policies were modified. RTL labels
  and narrow-screen navigation have focused widget coverage.
- `flutter gen-l10n`, `flutter analyze` and 36 tests passed; two opt-in live
  tests skipped. A running Web preview showed both screens on desktop; its POS
  column-width issue was subsequently fixed and verified by a widget layout
  assertion, not a second browser capture. Browser mobile capture remains
  unreliable. Reference typography, illustration, dashboard charts, POS
  scanner/payment interfaces and order workflows remain unfinished. The
  17-screen checklist in `FIGMA_DESIGN_AUDIT.md` explicitly tracks partial
  implementation; no screen is claimed visually complete.
- Next: finish dashboard visual composition and meaningful unavailable-data
  states, then complete POS/Orders presentation and reconstruct Inventory in
  the owner's sequence. Continue remaining management and customer screens;
  preserve live public catalog and avoid simulated production transactions.

- The owner stopped exhaustive auditing and requested immediate reconstruction.
  Added shared theme tokens, adaptive management navigation and preview-only
  language, dark-mode and experience controls. Management preview now opens
  `/dashboard`, with fictional inventory from the isolated repository and
  explicitly unavailable sales/order/alert data. The customer switch still
  opens only the public reference catalog. No production authorization or
  data access was changed. Demo data survives switching experiences but is
  discarded on exit.
- `flutter gen-l10n`, `flutter analyze` and the full local suite passed:
  34 tests, two opt-in live tests skipped. Running debug Web preview rendered
  the dashboard at desktop and a requested 390-pixel width. The capture tool
  clipped the mobile page; no trustworthy mobile screenshot comparison or
  pixel-level Figma parity is claimed. Desktop showed the new shell and KPI
  cards, but lacks reference fonts/illustration and real chart content.
  Android, iOS and Windows builds were not run.
- Next: finish dashboard visual details and responsive comparison, then POS,
  Orders, Inventory and remaining screens in the owner's stated order. The
  navigation intentionally lists only implemented routes; mobile has Dashboard,
  Inventory and More rather than the prototype's five items. Customer screens
  and most management destinations remain unimplemented. Preserve isolated
  preview repositories and avoid inventing financial or medical data.
- Earlier audit history follows; its instruction to finish exhaustive auditing
  before implementation has been superseded by the latest owner request.

- The owner paused feature work and requires direct Figma audit before UI
  implementation. Opened the supplied interactive site and confirmed it is
  GreenCare. Inspected both role navigations, all 17 main destinations and
  representative dialogs, including checkout and protected-action previews.
  Updated `FIGMA_DESIGN_AUDIT.md` with the screen-by-screen baseline,
  measured shell/type/button values and explicit remaining audit gaps.
- Compared the existing demo suppliers screen with the reference; the
  current hero/stacked layout and limited navigation materially differ.
  No Flutter presentation changes, database changes or Auth changes yet.
  Captures in this session exposed a viewport/screenshot mismatch: some
  requested mobile captures contain clipped desktop content. Do not treat
  those captures as verification; validate screenshot dimensions **and**
  visible breakpoint before reuse. Session-local captures are under
  `C:\Users\moham\.copilot\session-state\d916dccf-b2e8-4545-b728-1b5493458d63\files`;
  these are not repository assets and may not survive session cleanup.
- Next: finish the required component, dialog-state, RTL, tablet and
  desktop/mobile visual audit and obtain reliable screenshots, then start
  presentation reconstruction and per-screen visual comparisons. Do not
  claim parity or resume unrelated business-feature development. Base
  checkpoint: `79b01fa`.

### SB01-DEMO-001 — 2026-12-19

- Added opt-in `GREENCARE_DEMO_MODE` debug entry with management and customer
  choices; README contains the exact command. Management opens existing
  suppliers, local catalog and inventory against separate in-memory fictional
  repositories. Supplier/category/product drafts are temporary and discarded
  on exit; receiving purchases is disabled. The customer choice opens only the
  real public reference catalog. Banner and exit are localized and exposed to
  browser accessibility; no authentication bypass or private database access.
- Modified `lib/main.dart`, `lib/app/greencare_app.dart`, suppliers presentation,
  localization ARBs and added `lib/features/demo/` and focused entry/preview
  tests. No migrations, hosted writes, Auth changes or privileged credentials.
- Verification: formatter, localization generation, analysis, 33 local tests
  passed with two live tests skipped; the flag-enabled entry-point test passed.
  Browser exercised both choices, accessible exit and live attributed catalog.
  Release Web build with flag enabled showed normal unconfigured-catalog state,
  not preview; existing CupertinoIcons warning. No Android, Windows or iOS
  build performed in this task.
- Still blocked/incomplete: real authorized inventory/purchasing, Egyptian
  medicine-provider access, and most customer and management screens. The
  preview does not implement shopping, orders, stock writes or payments.
  Next: implement secure, tested protected inventory transactions and further
  actual screens; keep RLS and identity authorization intact.
- Base commit: `697da38`; this checkpoint's commit records the task.

### SB02-UI-002 — 2026-12-19

- The injected inventory UI requires an explicit matching location when the
  pharmacy or warehouse type is selected. It no longer displays all-location
  stock under a type-only selection. Updated inventory page, EN/AR labels and
  focused widget test; no database or Auth changes.
- `flutter gen-l10n`, Flutter analysis and 27 local tests passed; two opt-in
  live tests were skipped. The widget test uses fictional repository data.
  Aggregate stock across multiple locations of a type is not implemented.
- Next: implement server-scoped aggregate location-type filtering and
  pagination, and an authorized management runtime; do not claim inventory
  workflows or camera/barcode hardware are live. Base commit: `862aea0`.

### SB02-UI-001 — 2026-12-19

- Added the prioritized remaining-work checklist to `IMPLEMENTATION_STATUS.md`.
  The only live runtime screen remains public catalog browsing; inventory and
  supplier screens are still available only through the injected test harness.
- Inventory now clears old results when a new search/location is pending or
  fails, but retains them on a failed same-filter refresh. Keyboard-scanner
  submission searches immediately, cancels the debounce, and clear-search
  retains the selected location. English/Arabic labels and focused cubit/widget
  tests were added. No database, Auth, inventory or financial records changed.
- Verified Dart formatting, `flutter gen-l10n`, `flutter analyze` and 26 local
  tests (two live tests skipped). No physical scanner or camera was tested.
- The later SB02-UI-002 checkpoint above supersedes its earlier location-chip
  warning. Aggregate location-type filtering and authorized management
  transactions remain incomplete.
- Base commit: `1f7f060` on `development/supabase-runtime`; the branch was
  already one commit ahead of origin when work began.

### SB01-T005 follow-up — 2026-12-18

- Fixed catalog retry so it requests the failed page/search offset rather than
  the last successfully displayed page. Added unit and widget regressions in
  `frontend/greencare/test/global_catalog_test.dart`; changed the catalog
  cubit and page. No hosted writes, migrations, users or test fixtures.
- Verified formatter, `flutter analyze`, **23 local tests** (two live tests
  skipped), both opt-in live SDK tests, Android debug APK and configured Web
  build. Web retains the CupertinoIcons warning. Windows debug build requires
  host symlink support/Developer Mode; iOS was not run on Windows.
- Read-only hosted metadata confirms 3 recorded catalog migrations, all 11
  application tables with RLS, and 39 unverified Open Beauty Facts records.
  This does not verify authorized pharmacy-owner operations.
- Git base: `development/supabase-runtime` at `84f330a` before this change.
  Next: resolve the scoped Auth test authorization separately and continue
  independent catalog functionality; do not create an Auth user implicitly.

The latest owner decision supersedes older paid-branch gates and the earlier
push prohibition: use the existing development project, additive migrations,
isolated non-destructive test records, and a dedicated Git development branch/PR.
No paid branches, extra infrastructure, resets or forced pushes.

- Applied `202612180001`, `20261218205105`, `20261218205342` through CLI migration
  tracking. All 11 GreenCare tables have RLS. API exposure adds only `greencare`
  while preserving `public` and `graphql_public`; Auth config was left unchanged.
- `supabase/tests/catalog_development.sql` passed twice with complete fixture
  rollback; exact test IDs were checked absent. It verifies security grants,
  non-medicine public reads, invalid bounds, non-member denials, price and
  publication constraints. It does not verify an authorized owner write.
- Runtime main initializes official SDK from public defines and opens real
  `ReferenceCatalogRepository` browsing. No legacy HTTP sessions/DI at runtime.
  `GlobalCatalogPage(canConfigure: false)` hides protected configuration actions.
  The old injected fake-repository widget harness remains for management UI tests.
- Open Beauty Facts API returned 258 Egypt-tagged source records; the bounded
  first page yielded 39 named records, now in Supabase as unverified references.
  `scripts/sync_open_catalog.ps1` handles manual attributed refresh; it never
  writes pharmacy prices or stock, infers origin, or imports photos. OFF's
  endpoint returned an access restriction; no food data or bypass. EDA and
  licensed Egyptian medicine/distributor integration remain blocked on access.
- Attribution and dataset reuse: `THIRD_PARTY_NOTICES.md`. Public reference
  reads are source-specific RLS; no anonymous management access was introduced.
- Ignored `supabase/.temp/public-runtime.json` contains public URL/key only.
  From frontend/greencare, `flutter run --dart-define-from-file=../../supabase/.temp/public-runtime.json`.
  Never put secret/server/database credentials or test identity passwords there.
- Validation: analysis clean; 21 local tests pass; two separate live SDK tests
  pass (public pagination/search/attribution and private read/write denial).
  Runtime-configured web build passes with the existing icon-font warning.
  SQL artifact sync/verify passes. Android build pending. Windows/iOS not run.
- CI replaced the obsolete standalone backend job with Flutter-only checks;
  action hashes and SDK version pinned. Actual GitHub run still needs checking.
- Project Auth currently has zero users. A narrowly scoped temporary Auth user
  was requested through the asynchronous question; do not perform that operation
  until permission arrives. See `DEVELOPMENT_IDENTITY_TEST_PLAN.md`. Final auth
  UI remains deferred. Continue independent Supabase/UI work while waiting.
- Exact next task: authorized identity-based category/product/draft-selection
  tests, then protected runtime workspace/catalog integration and SB02 inventory/
  purchasing RPCs/repositories. Keep POS/storefront/orders/reports incomplete
  until their real transactional implementation and checks pass.

Everything below is historical and superseded where it conflicts with this
current checkpoint, including old unexecuted-SQL, absent-catalog and branch gates.

## Latest takeover checkpoint — authoritative

- **Git checkpoint:** `8d498e7` contains the preserved inherited rebuild plus
  this catalog/inspection milestone. Push to `origin main` was rejected by
  automatic approval review: direct default-branch mutation and broad commit
  contents require explicit trusted user approval. Nothing was pushed; do not
  bypass via another branch or indirect command. Await approval to publish.

- Previous SB01-T001 was partial; it remains IN_PROGRESS. New subtask
  SB01-T001A (standalone global catalog UI) is COMPLETED for offline criteria.
- Official CLI login works and local project link matches `ughstqmynlougwlwsbgm`.
  Management `db query --remote=... --read-only` succeeded, avoiding the failed
  direct database/password route. The dashboard name is `Pharmacy's Project`.
  Both GreenCare schemas and migration-history table are absent; `public` has
  no ordinary tables and broad default API grants. Branch listing is empty.
  See `SUPABASE_INSPECTION.md` and `database/inspect_supabase.sql`.
- Added token-free `GlobalCatalogRepository`, implemented by the existing
  Supabase repository, plus standalone `GlobalCatalogPage`/Cubit. Supports
  bilingual search, manual barcode/type filters, 25-row pages, explicit exact
  decimal price/cost, optional local category, minimum stock, draft selection,
  loading/error/retry, stale-response rejection and duplicate-submit guards.
  No route or DI registration was added. Never supply legacy dev-session
  tokens to Supabase. This is testable UI, not live Egyptian catalog access.
- Local SQL review fixed category-policy outer-column binding and NULL
  pagination bypass; full artifact regenerated. No hosted DDL or data writes,
  Auth/Storage mutations, provider imports or backup deletions were performed.
  These SQL corrections still require real PostgreSQL/RLS/RPC verification.
- Actual checks: Dart format; Flutter analyze (no issues); full suite **20
  passed**; web build passed with existing CupertinoIcons warning; generated
  SQL sync/verify and git diff whitespace checks passed. The four added tests
  use a fake repository and cover races, pagination failure, closure/double
  submit and Arabic compact price-validation/save behavior. No new Android,
  Windows, iOS, integration or database execution checks were run.
- Exact next action: obtain explicit authorization for a temporary isolated
  Supabase branch (including usage charges and deletion of that new branch),
  then validate the existing migration, grants, constraints, RLS and RPCs with
  fictional tenant identities, including category isolation and NULL bounds.
  Never use the other projects visible to the CLI login. Do not upgrade plans.
  Branch compute starts at USD 0.01344/hour plus usage; see inspection doc.
- After database checks, replace legacy identity context and wire this page
  and Supabase repositories. Core business RPCs and provider agreements remain
  unfinished; final auth UI stays deferred. The full project is not complete.

The section below is the inherited checkpoint, retained for historical details;
its connectivity blocker, test count and exact-next-action are superseded above.

## Current checkpoint

- **Current phase/task:** SB01 / `SB01-T001` Supabase scaffold and first
  catalog migration; `IN_PROGRESS`.
- **Last completed Supabase task:** none yet. The initial local foundation is
  implemented but PostgreSQL/RLS/RPC verification is blocked.
- **Owner direction:** Flutter + Supabase only; authentication UI remains
  deferred. Do not extend FastAPI/Python/Docker or create a development auth
  bypass. Existing legacy files are historical reference during incremental
  replacement and are not the target architecture.
- **Implemented:** `supabase/config.toml` exposes the isolated `greencare`
  schema; migration `202612180001_catalog_foundation.sql` defines identity,
  pharmacy membership, provider provenance, global catalog origin and market
  evidence, ingredients/variants/barcodes, custom categories/products, RLS,
  bounded owner/pharmacist search, draft-safe selection, and draft creation
  RPCs. Flutter's `SupabaseCatalogRepository` includes global search/selection
  calls, but is not registered in DI or connected to the catalog UI. The
  generated full SQL artifact is synchronized.
- **Documentation:** architecture, setup, schema, API/security, requirements,
  status, plan, changelog, known issues and handover now describe the rebuild.
- **Validation:** `flutter analyze` passed with no issues; the full
  `frontend/greencare` suite passed **16 tests**, including four
  Supabase-repository HTTP-fake tests; `flutter build web` succeeded with existing
  CupertinoIcons-font and Wasm dry-run warnings; SQL artifact generation and
  `-Verify` passed; `npx --yes supabase@latest config validate` passed using
  Supabase CLI 3.7.0; `git diff --check` passed. `flutter pub add` returned 1
  after updating dependencies due to Windows plugin symlink support. Follow-up
  Flutter checks succeeded.
- **Database:** no migration has been applied. Local SQL has not been parsed or run
  against PostgreSQL. There is no isolated Supabase branch/test project,
  publishable key, Auth test user, RLS/RPC result or live Flutter integration.
  Local CLI validation checks TOML shape only.
  Earlier verified-TLS read-only inspection was on the existing project and
  does not verify this migration or current schema state.
- **Latest connection attempt:** after the owner updated the ignored URL, it
  was parsed with percent-decoded credentials and `psql` configured for
  `verify-full` using the local CA. The session pooler again rejected password
  authentication; no schema query or write succeeded. The host, port and
  project-suffixed username have the expected format, percent escapes are well
  formed and no password placeholder was detected. Confirm the database
  password and pooler settings through the provider's secure configuration;
  never paste credentials into chat.
- **Latest catalog verification:** stale catalog refreshes and results after
  closure are ignored. The product form uses the active repository's accepted
  kinds, avoiding the HTTP API's rejection of the new Supabase-only kinds.
  `flutter analyze` and all 16 Flutter tests passed; the new compatibility
  widget test uses a fake repository, not a live API.
- **Legacy:** `backend/`, Docker/Compose, Alembic, API workflows and HTTP/Dio
  repositories still exist. Replace their dependent feature slices and
  document parity before deleting them; do not claim they are part of the
  target.
- **Git:** branch `main`, latest commit
  `e0f15a17f25fe3832ed651297b6e347cbdbe0bab`; current work is uncommitted.
- **External configuration:** an isolated Supabase branch/test project, public
  publishable key, and fictional Auth identities with pharmacy memberships are
  still needed for live integration. Never request or print service-role keys
  or secrets in chat.
- **Exact next action:** continue the catalog UI with global search, filters,
  pagination and explicit price/cost setup, using the repository methods
  already tested. Do not wire it to legacy development tokens. Validate the
  migration, RLS and RPC permissions against an isolated Supabase project
  before any hosted writes.

## Previous implementation history

Older PH task rows and the historical sections of the changelog record
FastAPI/Alembic functionality completed before the architecture pivot. They
are not evidence of Supabase feature parity. The prior Flutter widget tests
use fake repositories and do not establish live service behavior.
