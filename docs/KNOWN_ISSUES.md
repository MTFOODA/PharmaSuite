# Known issues and blockers

- The hosted Supabase database is reachable over verified TLS, but its business
  schema is not migrated. `public` default table privileges include both
  public API roles. Apply the locally tested RLS/revocation revision only as
  part of the full atomic migration after verified recovery readiness and
  review. The development-session flag alone does not ensure a private
  network; keep it disabled on publicly reachable servers.
- The hosted database contains Supabase Vault, absent from the available local
  tooling. A private Windows-account-encrypted PostgreSQL archive was created
  and decoded successfully, but no compatible isolated restore environment is
  available. Archive readability does not prove complete recovery, including
  managed roles, external storage or Vault keys.
- The Flutter client has debug-only session selection, supplier/purchase
  workflows, product/category catalog, and a read-only batch/location inventory
  list. These screens are widget-tested with fake repositories only; no live
  Flutter-to-FastAPI workflow has been verified. Inventory adjustments/
  reservations, shelf/alert/transfer screens, POS, customer commerce,
  orders/delivery, reports, payments, staff/settings and remaining business
  modules are not implemented. The backend exposes health, verified identity,
  self-profile provisioning, active pharmacy memberships,
  and owner/pharmacist-protected category, custom-product, listing, barcode,
  verified local-reference catalog APIs, role-protected inventory listing and
  read-only FEFO availability, transactional batch receiving, storage-position
  listing/creation, per-location stock thresholds, manual low/out/expiry alert
  reconciliation, and atomic location/position transfers, supplier
  CRUD/category links, and transactional purchase receiving/history, plus
  local-only fictional development sessions. Scheduled alert delivery,
  transfer cancellation, and remaining stock and financial mutations require
  implementation and tests.
- Inventory location-type chips currently filter the location selector, not
  inventory rows when no specific location is selected. Server-side type
  filtering and its pagination semantics remain to be implemented.
- Supplier/purchase API and UI scope is partial: the UI supports supplier
  listing/creation, purchase history and receiving, but is tested only with
  fakes and is not live-integration verified. Supplier editing/archive,
  discount/tax configuration, invoice attachments, supplier-payment settlement
  and reporting are not implemented. The purchase subtotal must not be
  presented as a tax-inclusive payable amount.
- JWT verification has been tested with generated keys, not a real user token.
  HS256 and online session-revocation checks are not implemented; confirm the
  active Supabase signing method and required revocation policy before release.
- Flutter doctor reports missing Android command-line tools and unaccepted or
  unknown licenses, and missing Visual Studio C++ build components. Chrome was
  not detected; Edge is available. iOS builds require macOS.
- The prototype was audited across all main screens and representative dialogs,
  but not every dialog state, keyboard path, animation or tablet viewport.
- Supabase public client configuration, Google OAuth setup, secure backend
  deployment, payment provider access, and legal/clinical review are pending.
- Platform launcher icons and application identifiers are generated
  placeholders. Android release signing is not configured.
- The local Compose database user is an initialization superuser. Production
  requires separate least-privilege roles, secret management and network review.
- No production deployment, DNS change, live payment, prescription workflow,
  security audit or physical-device validation has been performed.
