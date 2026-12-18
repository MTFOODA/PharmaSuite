# GreenCare / Pharmacy Suite

GreenCare is a planned pharmacy-management and customer-shopping system for
Android, iOS, Windows, and Web. The intended architecture is Flutter, a FastAPI
backend, PostgreSQL, and Supabase Authentication. It is not yet a production
application: see [implementation status](docs/IMPLEMENTATION_STATUS.md).

## Start here

- [Project requirements](docs/PROJECT_REQUIREMENTS.md) and the two preserved
  specification documents linked from it.
- [Architecture](docs/ARCHITECTURE.md),
  [design audit](docs/FIGMA_DESIGN_AUDIT.md), and
  [implementation plan](docs/IMPLEMENTATION_PLAN.md).
- [Environment setup](docs/ENVIRONMENT_SETUP.md),
  [testing](docs/TESTING.md), and [handover](docs/AGENT_HANDOVER.md).

## Run the initial Flutter project

With the Flutter SDK installed:

```powershell
cd frontend\greencare
flutter pub get
flutter gen-l10n
flutter run
```

The current app displays a localized setup status only. The API, database
migrations, authentication and pharmacy/customer features are not yet
available. Do not use prototype figures, payment states, or sample data in
production. Do not configure production credentials in the client or commit
secrets. Deployment requires separate authorization.
