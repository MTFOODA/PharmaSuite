# Implementation plan

The status table in [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) is the
single source for task status, dependencies, results and remaining issues.
The full specifications contain detailed per-feature acceptance criteria.

1. **PH01 foundation:** inspect environment and approved design; preserve
   requirements and continuity documents; initialize Flutter; add localization,
   routing, dependency injection, design tokens, accessibility and tests.
2. **PH02 infrastructure:** configure isolated Docker PostgreSQL and backend;
   add FastAPI, SQLAlchemy, Alembic and a reproducible migration process.
3. **PH03 identity:** validate Supabase tokens, tenant membership and roles;
   implement customer authentication and platform-specific Google OAuth.
4. **PH04 catalog and inventory:** normalized catalog, batches, balances,
   movements, FEFO, concurrent reservations, transfers, alerts and shelves.
5. **PH05 pharmacy operations:** suppliers and purchases, POS, returns,
   dashboard, reports, staff and immutable audit history.
6. **PH06 shopping and orders:** published catalog, favorites, cart,
   addresses, server-validated delivery, orders and prescription review.
7. **PH07 integrations:** authorized payment providers, verified webhooks,
   manual InstaPay verification, notifications, scanner and realtime.
8. **PH08 delivery:** CI for each target, security/integration tests,
   migrations, deployment preparation and final cross-platform verification.

Dependencies include working identity and tenant authorization before private
business features, and transactional inventory before sales and checkout.
Production launch additionally requires clinical/legal review, configured
providers, secure infrastructure, and explicit deployment approval.
