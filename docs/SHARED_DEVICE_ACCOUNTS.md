# Persistent personal sessions and shared pharmacy devices

Current owner direction, 2026-12-23, supersedes earlier automatic biometric locks.

1. Sign in once. Closing/reopening or backgrounding restores the current account
   without an automatic lock. Explicit Logout removes this device's session;
   server revocation, deactivation or cleared storage may require a new login.
2. In Account security, enroll **Fingerprint / passkey sign-in** while signed in.
   The OS creates a discoverable credential registered with Supabase. After
   Logout, sign-in starts a new server challenge and creates a fresh session
   only after device verification. Cancellation never signs in. Verification
   may use biometrics, screen PIN or a security key, not exclusively fingerprint.
3. Logout preserves the credential, not a second refresh token/password. Disable
   the switch while signed in to revoke that account's remembered credential.
   Local user/key IDs are account-scoped: disabling one enrollment does not erase
   another employee's metadata. The OS/password manager also manages credentials.
4. Username/password and previously linked Google remain alternatives. Public
   registration stays disabled; mandatory initial-password gates remain.
5. **Switch user / تبديل المستخدم** lists active same-pharmacy members. Choose a
   colleague and enter their password. Failure preserves the current account;
   success replaces the single session. Selecting a name alone never grants access.

## Persistence and authorization

Web retains SDK browser persistence/PKCE. Native platforms use SecureSessionStorage
with OS secure storage, project-scoped keys, ordered writes and compatible cipher
options (backup migration, no automatic reset on error). Native login/switch
awaits persistence. Identity-keyed trees and generation checks discard stale loads.

SupabasePasskeySessionVault retains user/key IDs only. Private keys stay in the
OS/password manager. The SDK's experimental Auth register/sign-in API is isolated.
Every ceremony requires user verification; registration also requires a discoverable
credential. Auth issues the fresh session. Refresh never opens a biometric prompt.

staff_switch_directory exposes only ID, username and role to active password-
activated members. account-login derives the actor from Auth, verifies both
memberships and the target password, and audits actor/target/pharmacy. Local-scope
logout removes the old device session; other devices remain signed in. Network
cleanup failure may delay remote revocation, but no old session stays on device.
There are no saved passwords or multiple staff refresh tokens for one-tap bypass.

## Setup and acceptance

See [deployment configuration](PHARMASUITE_DEPLOYMENT.md) for the owner-enabled RP
and Android certificate association. Web, Android and Windows detect support.
iOS passkeys remain unavailable until genuine Apple team/Associated Domains setup;
ordinary iOS account/session code is preserved, build requires macOS.

Owner previously confirmed old biometric prompts/persistence and Windows startup.
That does not verify the new passkey ceremony. Mocked Auth/platform and native
WebAuthn-adapter tests cover logout/new session, cancellation, required verification,
revocation and account isolation. Real device enrollment remains pending; the
owner explicitly deferred mobile installation/testing in this batch.

## Shared icons

PharmaIcon uses recognizable outlined glyphs. Sun/moon shows the destination
theme; language uses the translation glyph. Google keeps its original transparent
G without a white tile; the emblem is preserved. Historical 3D interface artwork
is archived with provenance but no longer bundled.

References: [Supabase sessions](https://supabase.com/docs/guides/auth/sessions),
[Supabase passkeys](https://supabase.com/docs/guides/auth/passkeys),
[Google branding](https://developers.google.com/identity/branding-guidelines).
