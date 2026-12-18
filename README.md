# GreenCare / Pharmacy Suite

GreenCare is a Flutter pharmacy-management and customer-shopping application
for Android, iOS, Windows and Web. The current owner-directed target is
Flutter/Dart plus Supabase PostgreSQL, RLS, RPC, Edge Functions, Storage and
Realtime. Login and registration UI remain deferred. The repository is in an
incremental migration. The runtime now opens a real Supabase-backed public
reference catalog with attributed, Egypt-tagged Open Beauty Facts records.
Pharmacy management workflows remain incomplete and are not production-ready.

## Project guidance

- [Project requirements](docs/PROJECT_REQUIREMENTS.md)
- [Implementation status](docs/IMPLEMENTATION_STATUS.md) and
  [agent handover](docs/AGENT_HANDOVER.md)
- [Architecture](docs/ARCHITECTURE.md) and
  [Supabase migration plan](docs/SUPABASE_MIGRATION_PLAN.md)
- [Security](docs/SECURITY.md), [testing](docs/TESTING.md), and
  [known issues](docs/KNOWN_ISSUES.md)

## Flutter checks

Install Flutter/Dart, then from `frontend\greencare`:

```powershell
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
```

Supabase Flutter is initialized using public build-time configuration. On the
owner's machine an ignored public-only file is available:

```powershell
flutter run --dart-define-from-file=../../supabase/.temp/public-runtime.json
flutter test test/live_catalog_test.dart --dart-define-from-file=../../supabase/.temp/public-runtime.json
```

Never pass database, service-role or secret keys to Flutter. Without public
configuration, the app displays a configuration state. Legacy session token
issuance is no longer registered or called by the runtime. The public catalog
provides reference browsing only; pharmacy changes still require real identity
and tenant authorization. See [source notices](docs/THIRD_PARTY_NOTICES.md).

## Database source

Ordered SQL migrations live in `supabase\migrations`. A dedicated
`greencare` schema is configured in `supabase\config.toml`; the initial
three current migrations are applied to the existing development project. The
combined artifact is generated and verified with:

```powershell
.\scripts\sync_database_migration.ps1
.\scripts\sync_database_migration.ps1 -Verify
```

The owner authorized additive development migrations and scoped non-destructive
testing on the existing project. Do not create paid branches, reset schemas or
run destructive downgrade tests. See the [migration plan](docs/SUPABASE_MIGRATION_PLAN.md).
No Docker, Python backend, local database or production deployment is used by
the runtime. CI now runs Flutter checks without a standalone database.
