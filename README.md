# PharmaSuite

PharmaSuite is a Flutter pharmacy-management and customer-shopping application
for Android, iOS, Windows and Web. The current owner-directed target is
Flutter/Dart plus Supabase PostgreSQL, RLS, RPC, Edge Functions, Storage and
Realtime. The owner authorized real authentication and deployment on 2026-12-19/20.
The runtime now uses provisioned username/password accounts, an initial-password
change gate, optional Google identity linking and Android biometric session unlock.
Platform administrators create pharmacy owners; owners provision their own staff.
There is no public registration. Inventory, suppliers, receiving and named storage
use tenant-protected Supabase repositories. The connected workspace now includes
dashboard/reports, stock alerts, immutable receipts, FEFO cash POS, owner settings
and stock transfers. Real medicine dispensing and full customer checkout remain
gated/incomplete; this is a development application.

Sign-in now persists across app restarts using native secure storage and existing
Web session storage. Staff sharing devices can use the workspace **Switch user**
button, select a teammate and verify that teammate's password. See
[session behavior and user steps](docs/SHARED_DEVICE_ACCOUNTS.md).

Repository: https://github.com/MTFOODA/PharmaSuite. The existing Cloudflare Worker
is `pharmasuite`; deployment and Google setup are documented in
[the deployment guide](docs/PHARMASUITE_DEPLOYMENT.md). The new 3D emblem and
mobile/Web/Windows icons are recorded in [the brand guide](docs/PHARMASUITE_BRAND.md).

The approved pharmaceutical Light/Dark glass identity uses a
[shared design system](docs/PHARMA_GLASS_DESIGN.md). See the
[before/after gallery and verification limits](docs/visual-verification/glass-2026-12-20/README.md).

The live dashboard keeps two metric cards per row on phones/mobile web and
three-row alert/order previews. See more opens protected server-paged lists with
bilingual search and filters. Interface icons share an offline
[3D icon system](docs/PHARMA_3D_ICONS.md); latest [layout evidence](docs/visual-verification/compact-2026-12-21/README.md)
is explicitly distinguished from live visual acceptance.

## Project guidance

- [Project requirements](docs/PROJECT_REQUIREMENTS.md)
- [Implementation status](docs/IMPLEMENTATION_STATUS.md) and
  [agent handover](docs/AGENT_HANDOVER.md)
- [Populated pharmacy scenarios, provenance and initial login](docs/PHARMACY_DEMO_SCENARIOS.md)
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

`main.dart` loads the tracked public-only `config/runtime.public.json` asset on
every platform. Ordinary Run from the main file needs no extra arguments:

```powershell
flutter run
flutter test test/live_catalog_test.dart --dart-define-from-file=../../supabase/.temp/public-runtime.json
```

Complete build-time URL/publishable-key overrides are still supported. Native
and Web launch configurations are available when opening either the repository
root or `frontend/greencare` in VS Code; select the device normally. Never pass
database, service-role or secret keys to Flutter. Legacy session token
issuance is no longer registered or called by the runtime. The public catalog
provides reference browsing only; pharmacy changes still require real identity
and tenant authorization. See [source notices](docs/THIRD_PARTY_NOTICES.md).

## Development preview

From `frontend\greencare`, run the debug-only preview with public catalog
configuration:

```powershell
flutter run -d edge --dart-define=GREENCARE_DEMO_MODE=true --dart-define-from-file=..\..\supabase\.temp\public-runtime.json
```

The public configuration file must contain only the Supabase URL and
publishable key. Without it, omit the final argument; management preview still
works, but the public catalog displays its configuration message. The flag is
ignored in profile and release builds.

The management option opens the existing suppliers, local catalog and inventory
screens with fictional in-memory data. New demo suppliers, categories and
drafts disappear when exiting the preview; purchase receiving is unavailable.
The customer option opens only the live public reference catalog, **not** a
shop or checkout. Use the exit control in the banner to switch experiences.
No real pharmacy data, inventory transactions, orders or payments are provided
by the preview.

## Database source

Ordered SQL migrations live in `supabase\migrations`. A dedicated
`greencare` schema is configured in `supabase\config.toml`; the initial
ten current migrations are applied to the existing development project. All
43 application tables enable RLS; privileged RPC bodies are private. The
combined artifact is generated and verified with:

```powershell
.\scripts\sync_database_migration.ps1
.\scripts\sync_database_migration.ps1 -Verify
```

The owner authorized additive development migrations and scoped non-destructive
testing on the existing project. Do not create paid branches, reset schemas or
run destructive downgrade tests. See the [migration plan](docs/SUPABASE_MIGRATION_PLAN.md).
No Docker, Python backend or local database is used by the runtime. CI runs
Flutter checks without a standalone database. The owner authorized publishing
the development Web app to the existing Cloudflare Worker; deployment evidence
is recorded separately in the handover.
