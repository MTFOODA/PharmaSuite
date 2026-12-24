# PharmaSuite development deployment

## Passkeys and coverage refinement — 2026-12-23

Migration 16 (`20261223050506_delivery_coverage_and_location`) is applied and
rollback-tested. Preserve it and the original six-argument settings RPC; do not
reapply/recreate migrations. Existing accounts/prices/RLS were not reset.

Owner confirmed enabling Passkeys with display name PharmaSuite and RP ID
`pharmasuite.mtfooda.workers.dev`. Origins:
`https://pharmasuite.mtfooda.workers.dev` and
`android:apk-key-hash:rKmKJU5vn6s6GMV4BfIqp4hnsMKBMkDQ_piMIUtAlNU`.
`.well-known/assetlinks.json` associates `com.example.greencare` with actual debug
certificate SHA-256:
`AC:A9:8A:25:4E:6F:9F:AB:3A:18:C5:78:05:F2:2A:A7:88:67:B0:C2:81:32:40:D0:FE:98:8C:21:4B:40:94:D5`.
Release/Play signing needs its real additional certificate/origin, never wildcard
origins. iOS needs genuine Apple team/Associated Domains and macOS build setup.

Web loads the original local adapter before Flutter and delegates to native
navigator.credentials; no external CDN/custom signing implementation. SDK 2.18.5
passkeys are experimental and isolated. See [current session/account
behavior](SHARED_DEVICE_ACCOUNTS.md). Physical enrollment/sign-in is pending;
the owner deferred mobile installation/testing. No phone action in this batch.

Foreground GPS permission is requested only on Use current location; Web needs
HTTPS/permission and Windows needs OS location services. Manual coordinates
remain available. No automatic save or background tracking occurs. Delivery
coverage preferences do not imply that customer checkout is complete.

2026-12-22: native secure session persistence and same-pharmacy staff switching
are implemented. See [user steps, authorization and test boundaries](SHARED_DEVICE_ACCOUNTS.md).
Migration 15 and the existing account-login Edge update are applied; no Auth
schema setting/password reset is needed. Native upgrade may require one login
because previous ordinary native sessions were memory-only.

Repository: https://github.com/MTFOODA/PharmaSuite, branch
`development/supabase-runtime`. Preserve history and open a PR for main;
do not force-push or merge past repository protections.

The existing Cloudflare Worker is `pharmasuite`, account
`191dfbad351e265b9f10d46ec543e5fd`. The expected URL is
https://pharmasuite.mtfooda.workers.dev. A URL is not deployment evidence;
record the actual deployment ID and HTTP checks in the handover.

`wrangler.jsonc` publishes the Flutter Web output as static assets with SPA
fallback. `--keep-vars` preserves remote Worker variables. No DNS, custom domain,
paid service or backend server is required. Only the public Supabase URL and
publishable key are bundled from `frontend/greencare/config/runtime.public.json`.
This file is deliberately public; it contains no service-role key or user token.
The shared main entry point loads it automatically on Android/iOS/Windows/Web.
Plain `flutter run` and the main file's Run button work without extra arguments;
a complete pair of compile-time overrides remains supported for explicit builds.
The editor launch files apply to the main-file Run links and use Web port 8080,
matching the existing local development CORS origin without changing hosted
permissions. They retain the selected device for Android/Windows/Web. If running
Web manually from a terminal, use `flutter run -d edge --web-port=8080` for the
existing authenticated Edge Function origin. Google local callback/consent still
needs its separately documented provider setup; initialization does not verify it.

Local release from `frontend/greencare`:

```text
flutter pub get
flutter gen-l10n
flutter build web --release
```

From the repository root:

```text
npm ci
npx wrangler deploy --dry-run
npm run deploy
```

For the existing Cloudflare Git build integration, select **MTFOODA/PharmaSuite**,
repository root `/`, build command `npm run build`, deploy command
`npm run deploy`. The build script uses the official Flutter SDK, pinned to
3.47.7 when it needs to download it. Select the development branch for the
development app; do not automatically merge it to main. Cloudflare dashboard
integration settings are separate from a successful manual deployment.

## First login and Google

- Sign in as the owner-requested `fooda` account with the separately supplied
  initial password. The initial password is not present in this repository.
- Change it on the mandatory account-security page before management is enabled.
  The old password is verified through Auth; password storage belongs to
  Supabase Auth. Public signup is disabled, and provisioned users receive no
  email confirmation message.
- The platform administration page creates a pharmacy and its owner together.
  That owner can create pharmacist, cashier and warehouse accounts in their own
  pharmacy. Newly created accounts also change their initial password first.
- In the Google Cloud Web client, add this **Authorized redirect URI**:
  `https://ughstqmynlougwlwsbgm.supabase.co/auth/v1/callback`.
  The latest screenshot contained a callback with `?utm_...` appended. Remove
  every query parameter and use the exact URL above to fix
  `redirect_uri_mismatch`. Do not place the Cloudflare callback here instead.
- Supabase's site URL is the Cloudflare origin. Its redirect allowlist includes
  `https://pharmasuite.mtfooda.workers.dev/auth/callback` and
  `io.pharmasuite.app://login-callback`. Google was already enabled; its existing
  client ID, secret and nonce checks were preserved.
- Link Google from account security after a password sign-in, then test signing
  out and using Google. If the OAuth consent screen is still in Testing, add the
  intended Gmail accounts as Google test users. Consent must be completed by the
  account holder. No Gmail password or client secret is needed in Flutter.
- Android biometric unlock is optional: every unlock explicitly calls local_auth
  with biometricOnly, then validates the current session with Auth. The one SDK
  session stays in OS secure storage; no password or second biometric refresh
  token is stored. Cancelling leaves the UI locked. It is not browser fingerprint
  login. Devices without enrolled/supported biometrics use password login.
  Physical prompt/cancel/relaunch verification remains with the device owner.
  Android activity themes use AppCompat as required by local_auth.

Supabase/app_links handles native callbacks;
Windows registers io.pharmasuite.app under the current user's Software/Classes
and forwards callbacks to the already-running engine; no Administrator needed.
Real harmless-link forwarding and Windows authenticated close/reopen pass.
Google account selection/consent completion is a separate user-owned step.
Flutter's competing native default deep-link handler is disabled following
[Flutter's plugin deep-link guidance](https://docs.flutter.dev/ui/navigation/deep-linking).

Google consent, the current Google-console callback, device biometrics, iOS and
Windows native acceptance and direct Figma comparison remain separate checks.
Do not label them passed based on a Web build or HTTP response.

References: [Cloudflare build settings](https://developers.cloudflare.com/workers/ci-cd/builds/configuration/)
and [Supabase Google setup](https://supabase.com/docs/guides/auth/social-sign-in/auth-google).

## Published development release, 2026-12-20

Published successfully to https://pharmasuite.mtfooda.workers.dev, Worker version
`f2e5199d-29fe-43c1-9ff5-2b80b07b98ff`. Seven HTTP/byte-match checks pass, including
the brand/icon assets and `/auth/callback` SPA fallback. Real browser acceptance
is pending; tools report no browser host/native pipe. Manual deployment preserves
existing variables and does not update the separately stored Git build settings.
