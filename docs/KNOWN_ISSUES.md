# Known issues and blockers

- The Flutter project displays a setup status only. The backend exposes health,
  verified identity, self-profile provisioning, active pharmacy memberships,
  and owner/pharmacist-protected category, custom-product, listing, barcode,
  verified local-reference catalog APIs, transactional batch receiving,
  read-only FEFO availability, storage-position listing/creation, per-location
  stock thresholds, manual low/out/expiry alert reconciliation, and atomic
  location/position transfers, supplier CRUD/category links, and transactional
  purchase receiving/history, plus local-only fictional development sessions.
  Flutter
  sign-in, profile editing, membership administration, inventory
  adjustments/reservations, scheduled alert delivery, transfer UI/cancellation,
  purchase screens, and remaining
  business modules do not exist. Those remaining stock and financial mutations
  require implementation and tests.
- Supplier/purchase API scope is partial: discount/tax configuration, invoice
  attachments, supplier-payment settlement and reporting are not implemented.
  Purchase screens and frontend/backend integration remain absent. The
  purchase subtotal must not be presented as a tax-inclusive payable amount.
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
