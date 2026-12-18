# Known issues and blockers

- In the injected inventory UI, pharmacy/warehouse chips filter the
  location selector only. If no particular location is selected, stock still
  comes from all locations; correct server-scoped filtering and pagination are
  not implemented.
- Three catalog migrations are applied to the existing development project.
  Hosted rolled-back fixture tests and two live public SDK tests pass. No
  paid branch or destructive reset/downgrade was used.
- Official CLI login and management-based read-only SQL access are verified;
  the local link matches the requested project. Public-only local runtime
  configuration is ignored by Git. No Auth users exist; protected RPC success
  paths require scoped permission to provision a fictional test identity.
- Runtime DI is Supabase-only; public reference browsing works. Management
  screens remain backed by legacy contracts in injected widget tests until
  their protected Supabase slices are completed. HTTP session issuance is
  no longer registered or called by the application entry point.
- Authentication UI is intentionally deferred. Management screens need
  isolated, real Supabase Auth users and authorized memberships; do not restore
  anonymous development management access.
- The legacy `backend/`, Docker Compose, Alembic migrations and workflows are
  still present pending feature parity and a safe retirement checkpoint.
- No Supabase inventory, batch/FEFO, shelves, alerts, transfers, purchases,
  POS, returns, checkout, orders, reports, staff, settings or customer
  storefront RPCs have been implemented.
- Open Beauty Facts provides 39 real Egypt-tagged community records. Open Food
  Facts access was restricted. Egyptian medicine/distributor feeds, verified
  registration, payments and regulatory approval remain unavailable.
- Security advisors reported pre-existing public `rls_auto_enable()` definer
  function execution grants. It is outside the dedicated application schemas
  and was not changed. No GreenCare security warnings were reported.
- The only known full database archive is EFS-encrypted with this Windows
  account and has not been restore-tested. The owner authorized deleting this
  exact archive and checksum after end-to-end Supabase configuration
  verification despite no alternative copy; that verification is still
  blocked and deletion has not occurred.
- Cloudflare hosting, a production build pipeline, Android release signing,
  Windows plugin symlink support and iOS-on-macOS verification remain
  incomplete. An Android debug APK build passed.
