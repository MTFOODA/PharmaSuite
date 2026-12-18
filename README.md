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

The current app displays a localized setup status only. The local API provides
health checks, token-verified identity, self-profile provisioning, and
read-only access to the authenticated user's active pharmacy memberships,
plus tenant- and role-protected pharmacy catalog endpoints for categories,
custom products, listing state, barcode lookup, and verified local reference
search, transactional inventory receiving, and expiry-safe FEFO availability.
Tenant-scoped storage positions, per-location stock thresholds, and
reconcilable stock alerts and atomic stock transfers are also available through
FastAPI. Alembic revisions `20261218_01` through `20261218_05` provide identity,
catalog, and inventory schema. Flutter catalog/inventory UI, stock adjustments,
reservations, transfer UI, scheduled alert delivery, sign-in, profile editing,
and other pharmacy/customer features are not yet available.

## Local API and database

Copy `.env.example` to `.env`, set a local-only PostgreSQL password, then:

```powershell
docker compose up -d --build
docker compose ps
docker compose run --rm --no-deps api alembic upgrade head
Invoke-RestMethod http://127.0.0.1:8000/health/live
Invoke-RestMethod http://127.0.0.1:8000/health/ready
docker compose down
```

The database volume persists when stopped. This Compose configuration is for
local development only; see [environment setup](docs/ENVIRONMENT_SETUP.md)
before use. Do not use prototype figures, payment states, or sample data in
production. Do not configure production credentials in the client or commit
secrets. Deployment requires separate authorization.
