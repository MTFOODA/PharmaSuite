# Known issues and blockers

- The Flutter project displays a setup status only; the backend exposes health,
  verified identity, self-profile provisioning and read-only active pharmacy
  memberships. The migration covers identity/tenancy; sign-in, profile editing,
  membership administration and business operations do not exist. Operational
  permission enforcement and atomic authorization for business mutations
  remain unimplemented.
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
