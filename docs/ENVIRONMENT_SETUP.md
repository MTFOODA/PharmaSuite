# Environment setup

## Flutter

Install Flutter/Dart for the selected platform. From `frontend\greencare`:

```powershell
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
```

The official `supabase_flutter` package is a dependency. No publishable
Supabase key is currently configured in the project. When wiring the runtime,
provide environment-specific public values at build time, for example:

```powershell
flutter run `
  --dart-define=SUPABASE_URL=https://ughstqmynlougwlwsbgm.supabase.co `
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<public-publishable-key>
```

The placeholder above is not a credential. Never put the database connection
string, service-role key or private provider credentials in Flutter defines.
Do not add real values to tracked files.

## Supabase migrations

The existing CLI login and link were verified on 2026-12-18. Management-based
`db query --remote=ughstqmynlougwlwsbgm --read-only` succeeds without the
previously failing direct PostgreSQL connection. See
[inspection results](SUPABASE_INSPECTION.md) for metadata and exact commands.

The repository includes `supabase/config.toml` and ordered SQL migrations.
Local Supabase CLI development currently uses Docker, which is not the target
runtime. Do not start a local stack or apply migrations to the application
project as a substitute for an isolated test project. The required next
verification environment is a separate Supabase branch/test project with
fictional data and its own publishable configuration.

The supplied PostgreSQL connection file and CA certificate are private,
ignored local files. They were used for prior read-only TLS inspection only;
the new client uses the public Supabase API and does not consume DB credentials.
Never print, commit or copy private connection data.

## Current platform limitations

Previously observed host issues: Android command-line tools/licenses and
Visual Studio C++ components were missing; iOS build verification requires
macOS. These platform limitations are unchanged and must be rechecked before
release.
