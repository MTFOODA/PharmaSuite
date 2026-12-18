# GreenCare / Pharmacy Suite

GreenCare is a Flutter pharmacy-management and customer-shopping application
for Android, iOS, Windows and Web. The current owner-directed target is
Flutter/Dart plus Supabase PostgreSQL, RLS, RPC, Edge Functions, Storage and
Realtime. Login and registration UI remain deferred. The repository is in an
incremental migration: existing screens still use legacy HTTP repositories;
they are not yet Supabase-connected or production-ready.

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

Supabase SDK dependency is present. The publishable client key is not
configured in this repository; privileged database and service-role keys must
never be passed to Flutter. Supabase-connected feature execution remains
blocked until the client repositories, RLS/RPC integration and isolated test
environment are implemented.

## Database source

Ordered SQL migrations live in `supabase\migrations`. A dedicated
`greencare` schema is configured in `supabase\config.toml`; the initial
migration is local-only and has not been applied to the hosted project. The
combined artifact is generated and verified with:

```powershell
.\scripts\sync_database_migration.ps1
.\scripts\sync_database_migration.ps1 -Verify
```

Do not run `supabase db push` against the application project. First establish
an isolated Supabase branch/test project and verify recovery; see the
[migration plan](docs/SUPABASE_MIGRATION_PLAN.md). No Docker, Python backend,
local database or production deployment is part of the target architecture.
