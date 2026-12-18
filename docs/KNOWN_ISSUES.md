# Known issues and blockers

- Only the catalog foundation migration exists. It has not been parsed by a
  PostgreSQL server or run on an isolated Supabase branch/test project.
- Official CLI login and management-based read-only SQL access are verified;
  the local link matches the requested project. No preview branches exist.
  See `SUPABASE_INSPECTION.md`. No Flutter publishable configuration or
  isolated Auth identities are wired. No hosted writes or RLS tests ran.
- Flutter has the Supabase SDK dependency but its existing catalog, supplier,
  inventory and development-session repositories still call legacy FastAPI.
  Their UI tests use fakes; they are not connected to the new schema.
- Authentication UI is intentionally deferred. Management screens need
  isolated, real Supabase Auth users and authorized memberships; do not restore
  anonymous development management access.
- The legacy `backend/`, Docker Compose, Alembic migrations and workflows are
  still present pending feature parity and a safe retirement checkpoint.
- No Supabase inventory, batch/FEFO, shelves, alerts, transfers, purchases,
  POS, returns, checkout, orders, reports, staff, settings or customer
  storefront RPCs have been implemented.
- Egyptian catalog provider authorization and API credentials are unavailable.
  No external product integration, payment provider, or regulatory approval
  is claimed.
- The only known full database archive is EFS-encrypted with this Windows
  account and has not been restore-tested. The owner authorized deleting this
  exact archive and checksum after end-to-end Supabase configuration
  verification despite no alternative copy; that verification is still
  blocked and deletion has not occurred.
- Cloudflare hosting, a production build pipeline, Android release signing,
  Windows C++ toolchain and iOS-on-macOS verification remain incomplete.
