# Testing

## Direct main / no-argument startup — 2026-12-22

Analysis clean; **177 tests pass / three opt-in live skips**. Four new config
checks load the real public asset without defines, preserve complete overrides,
and reject partial/nonpublic configuration. Actual main smoke now expects account
login, not the former missing-config page; its explicit preview-flag variant also
passes. Platform stores/links are mocked, SDK disposed, no Auth calls to live users.

Web release built without defines; plain Flutter run on Windows and physical
Android succeeded from lib/main.dart without runtime arguments and logged
Supabase initialization. Android install preserves data. iOS needs macOS;
browser interactive acceptance is separate from the build.

## Account/session follow-up — 2026-12-22

Analysis clean; **173 tests pass / three opt-in live skips**. Added secure storage
ordering/restart/delete, biometric restore lock, wrong/successful staff password,
old identity disposal/stale response, real SDK repository switching/local logout,
and bilingual/light-dark mobile picker checks. Four labelled widget renders are
in `visual-verification/accounts-2026-12-22/`. Capture with
`flutter test test/account_switch_test.dart --dart-define=PHARMA_CAPTURE_ACCOUNTS=true`.

`node --test scripts/test_account_login.mjs` runs six actual Edge-handler tests
with mocked network services (Node 22.18+ / local 24.20), no secrets or Docker.
CI includes this step. Hosted `supabase/tests/staff_switch_development.sql`
passed with fully rolled-back isolated memberships/pharmacies/audit, no Auth
or password mutation. Three live public-key-only rejection checks and grants/
RLS postflight pass. Migration count is 15. Full details/remaining signed-in
hardware acceptance: [shared device accounts](SHARED_DEVICE_ACCOUNTS.md).

## Latest compact records / native checks — 2026-12-22

Analysis clean; 159 default tests pass, three opt-in live skips. Focused compact
suite has 23 passing cases (320/390/768/1440 metrics across both languages/themes,
three-row previews, bilingual See more/search/filter, paging and stale responses,
asset coverage and high contrast). Capture command:
`flutter test test/compact_workspace_test.dart --dart-define=PHARMA_CAPTURE_COMPACT=true`.

Hosted `supabase/tests/workspace_lists_development.sql` passes with rollback-only
65-order/65-alert fixtures, full totals/pages, bilingual filters and tenant denial.
Postflight finds zero residual fixtures/missing RLS/anonymous list grants. All
14 migrations are synchronized by `scripts/sync_database_migration.ps1 -Verify`.
Web release/Android debug/Windows debug builds pass; physical Android install -r
and startup plus responsive native Windows launch pass without clearing data.
12 deployed HTTP/asset byte checks pass. See [report](visual-verification/compact-2026-12-21/README.md)
for precise hashes and visual limitations. iOS requires macOS. Older counts and
Windows setup blockers below are historical, not current results.

## Initial catalog development runtime verification (historical)

- `flutter analyze`: clean. Formatter checks must use tracked Dart files,
  excluding generated localization files (`git ls-files '*.dart'`).
- Default suite: 23 passed, 2 explicitly skipped live tests. The catalog
  retry tests cover a failed page and a failed new search, including the
  visible Retry button.
- `flutter test test/live_catalog_test.dart --dart-define-from-file=../../supabase/.temp/public-runtime.json`:
  2 passed against the real Data API with only a public key. No fixtures/writes.
- Runtime-configured web build passed with known CupertinoIcons warning.
- Hosted `supabase/tests/catalog_development.sql`: passed twice, fixtures fully
  rolled back and exact IDs checked absent. No destructive downgrade/reapply.
- All 11 app tables have RLS; all three migrations tracked. SQL artifact sync
  passes. Authorized-owner success paths need a real development Auth identity.
- Android debug APK built successfully with the existing Kotlin setting.
  Windows debug build attempted: blocked by host plugin symlink support /
  Developer Mode. iOS unavailable on this Windows host.
- Flutter-only CI replaces obsolete standalone database/Python CI; actual run
  result is pending. Live database tests are opt-in and never run on PR secrets.

Prior results below are historical.

## Latest takeover checks — 2026-12-18

Formatting and `flutter analyze` passed; full Flutter suite: **20 passed**.
`flutter build web` passed with the existing CupertinoIcons-font warning.
Four new fake-repository tests cover bilingual search races, failed-next-page
recovery, close/repeated-submit handling and a 320px Arabic RTL draft form with
required exact price validation. No live provider or Supabase authorization is
implied by those tests. `GlobalCatalogPage` remains standalone pending runtime
identity migration.

The reusable metadata query `database/inspect_supabase.sql` ran through official
CLI management with `--read-only`; see `SUPABASE_INSPECTION.md`. SQL artifact
generation/verification and whitespace checks passed. The application migration,
including local category-policy/NULL-bounds corrections, is unexecuted. Isolated
RLS/RPC tests and new Android/Windows/iOS builds remain unrun.

## Verified in the current Supabase rebuild

- `flutter analyze`: passed with no issues after adding the Supabase Flutter
  package.
- `flutter test`: all 9 widget tests passed. These use fake repositories and
  exercise the existing transitional UI; they do not call Supabase.
- `scripts/sync_database_migration.ps1 -Verify`: passed after generating the
  combined SQL artifact.
- `npx --yes supabase@latest config validate`: passed with Supabase CLI 3.7.0.
  This validates only the local TOML config, not hosted access or migrations.

## Not yet verified

The new SQL has not been run through PostgreSQL, a Supabase branch or a
database test runner. No RLS, RPC, concurrency, migration rollback, Supabase
Auth or end-to-end Flutter/database test has run. The first migration must be
verified on a separate Supabase branch/test project with fictional records
before hosted changes.

## Commands

From `frontend\greencare`:

```powershell
flutter analyze
flutter test
```

From the repository root:

```powershell
.\scripts\sync_database_migration.ps1 -Verify
npx --yes supabase@latest config validate
```

Do not run tests, seeds, migrations or destructive SQL against the existing
application database. Do not use the legacy FastAPI test suite as evidence for
the new Supabase implementation.
