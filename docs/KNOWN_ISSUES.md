# Known issues and blockers

2026-12-22: native Windows and Android builds/install/startup now pass. The live
workspace includes dashboard, FEFO cash POS, immutable receipts, reports and
transfers; full customer checkout and complete order processing remain partial.
Dashboard previews are capped at three; complete order/alert search and paging
are live protected RPCs, not the prior snapshot-limited lists. Direct live visual/
motion acceptance, Google consent and hardware biometrics remain pending.

Latest PharmaSuite account runtime (2026-12-20) supersedes older auth deferral:
provisioned accounts/roles, initial-password gate and basic inventory/purchasing/
storage repositories are live. Google-console callback/consent and Android
hardware biometric unlock are still unverified. Cloudflare Git build settings
remain separate from manual deployment; see `PHARMASUITE_DEPLOYMENT.md`.
Checkout/POS/receipts/reporting and pharmacist catalog verification are partial.
All-screen direct visual parity remains pending because visual hosts are absent.
The Supabase advisor flags a pre-existing unrelated public function and disabled
paid leaked-password protection; no unrelated object or paid setting was changed.

The older list below is historical; use the latest status/handover for acceptance.

- In the injected inventory UI, pharmacy/warehouse chips require selecting
  one matching location. Aggregated stock across all locations of a type,
  including server-scoped filtering and pagination, is not implemented.
- Three catalog migrations are applied to the existing development project.
  Hosted rolled-back fixture tests and two live public SDK tests pass. No
  paid branch or destructive reset/downgrade was used.
- Official CLI login and management-based read-only SQL access are verified;
  the local link matches the requested project. Public-only local runtime
  configuration is ignored by Git. No Auth users exist; protected RPC success
  paths require scoped permission to provision a fictional test identity.
- Normal runtime DI is Supabase-only; public reference browsing works.
  An explicitly enabled debug preview exposes management screens using
  ephemeral fictional repositories, not protected Supabase slices. Purchase
  receiving is disabled and the customer entry is reference browsing only.
  HTTP session issuance is not registered or called by the runtime.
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
