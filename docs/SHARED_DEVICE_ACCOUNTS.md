# Persistent sessions and shared pharmacy devices

2026-12-22 follow-up: personal phones retain one active user's encrypted SDK
session until explicit logout or server invalidation. Enrolled phones show
**Session locked**, not a fresh-login form. Each unlock calls the OS biometric
prompt explicitly; cancelling preserves the lock. **Use password instead** opens
the existing username/password fallback, and **Sign out / use another account**
clears this device's session. Google is offered after explicit logout, not as a
way around an existing biometric lock. Shared staff switching remains available
inside an authorized pharmacy; it does not keep several users' tokens on a phone.

Owner request, 2026-12-22: correct theme/Google icons, keep sign-in across app
restarts and let several staff members share pharmacy devices quickly.

## Using the application

1. Sign in once with your existing account. Closing/reopening the native app or
   reloading the website restores its saved session. Sign out explicitly when
   you want to remove this device's session.
2. Inside the pharmacy workspace, use **Switch user / تبديل المستخدم** in the
   top bar. The searchable list contains active users of that pharmacy, including
   its owner. Select a colleague and enter **that colleague's password**.
3. A wrong password leaves the current account connected. Success opens the
   pharmacy under the selected user's real permissions and identity. Existing
   mandatory initial-password change still applies.
4. The owner adds staff through the existing staff-provisioning screen. Four
   staff can share two devices; this feature does not impose a two-device or
   two-user limit, nor require four simultaneous stored sessions on one device.

The current native version previously kept ordinary sessions only in memory.
Its first update cannot recover an unsaved session from the terminated old
process: sign in once in the new version if needed. Existing biometric-enrolled
users retain their unlock path. No password/account reset is performed.

## Session implementation

`main.dart` enables Supabase persistence on all supported platforms. Web keeps
the SDK's existing browser storage and PKCE handling. Android/iOS/Windows use
`SecureSessionStorage`, backed by the already installed flutter_secure_storage
plugin and isolated by project host. It stores the SDK session, never a password.
Ordered writes/deletes prevent an older write completing after logout; a failed
update attempts to remove the old stored session rather than restore a previous
employee on the next launch. Browser data clearing, server revocation, account
deactivation and Auth session policies can still require sign-in again.

Supabase's existing refresh flow remains enabled. No session lifetime, signing,
refresh-token-reuse, public-signup or RLS setting was weakened. Native startup
and backgrounding still honor optional biometric lock. When a current session
was refreshed while locked, biometric unlock validates that current identity
instead of replaying an obsolete saved refresh token. A new identity clears the
previous biometric enrollment; each user can enroll again on their own account.
There is now only one securely stored SDK session, no second biometric refresh
token. Both secure-storage callers use the same cipher configuration, with backup
migration and resetOnError disabled. This fixes the earlier default/biometric
namespace conflict. Fresh local_auth verification protects UI unlock; it is not a
claim that the session's encryption key requires biometric authorization on every
background token refresh. No refresh operation silently opens the locked UI.
Native repository login/switch waits for disk writes; session events wait for
persistence before notifying account consumers. Hardware acceptance is separate.

## Switching and authorization

- `staff_switch_directory` returns only user ID, username and role. It requires
  an active, password-activated member of the requested pharmacy. No email,
  password, token, other-pharmacy team or public directory is exposed.
- Existing `account-login` Edge Function supports a switch request in addition
  to ordinary login. Auth `/user` derives the initiating actor. A service-only
  authorizer checks both memberships, then existing throttling and Supabase
  password authentication verify the selected account. The returned Auth user
  must match the selected target. Membership is checked again before returning
  tokens, and `account_audit` records actor, subject, pharmacy and action.
- Flutter installs the new session only after successful validation. It removes
  the old device's session through local-scope logout using the old access token;
  other devices remain signed in. If that network cleanup fails, the old session
  is no longer stored on this device, although server revocation may be delayed.
- No passwords or multiple staff refresh tokens are saved for one-tap bypass.
  Picking a name alone never assumes that user's permissions. Account-keyed
  route subtrees recreate pages/Cubits on identity changes, and generations
  discard stale account loads. Staff do not inherit another user's basket state.
- Migration `20261222051131_staff_switch_directory.sql` adds functions only.
  Private elevated bodies have empty search paths, narrow grants and explicit
  membership checks; exposed wrappers are invoker-only. Authorizer execution is
  service-role only. All existing 43 application tables retain RLS.

## Icons

Every theme toggle now uses `PharmaThemeIcon`: sun in dark mode (switch to light),
moon in light mode, from local 3D assets with reduced-motion-aware switching.
Google sign-in/link actions use `PharmaIcon.google`, the official unmodified
colored G with its original transparent pixels, rather than the generic user
image. Owner follow-up removed the extra white icon tile in both themes; the
existing labelled button boundary remains. This provider mark is
an intentional brand exception to the dimensional icon system.

Source: [Google branding guidelines](https://developers.google.com/identity/branding-guidelines),
[official G asset](https://developers.google.com/static/identity/images/g-logo.png).
Downloaded 2026-12-22, SHA-256
`d1ce9c2af0b10a7333abc99bc706f9a6a199e5b65bf3e3009624f076b8638e6a`.
It is not covered by the 3dicons CC0 license. Supabase session behavior follows
[sessions](https://supabase.com/docs/guides/auth/sessions) and
[local-scope sign-out](https://supabase.com/docs/reference/dart/auth-signout).

## Verification boundary

Analysis clean; 173 Flutter tests pass, three opt-in live tests skipped.
Includes persistence ordering/restart/logout, biometric startup locking, wrong
password preservation, successful switching, stale-load rejection, account-page
recreation, SDK repository token installation/local logout, bilingual/theme
mobile dialog interactions and icon assets. Six Node tests execute actual Edge
handler logic against mocked network services, without credentials or Docker.

Hosted SQL rollback test verifies minimal same-tenant directory, cross-tenant/
forged-actor denial, suspended memberships, audit and service-only execution.
No Auth records or passwords changed. Postflight: 15 migrations, zero fixture
pharmacies, missing RLS, exposed definer bodies or anonymous switch grants.
Three public-key-only live checks reject unauthenticated Edge switching and both
anonymous RPCs. Advisors retain only the three previously documented unrelated
public-function/Auth-paid-option warnings. Signed-in physical-device switching,
biometric prompts and browser/native visual acceptance remain manual checks.
