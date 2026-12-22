# Session and switch-user presentation — 2026-12-22

Four images here are **widget-test renders using fictional accounts**, not live
staff, native screenshots, or evidence of actual biometric/Google consent.
The application's existing pharmaceutical glass background and bilingual
typography remain in use. Full session/security behavior is documented in
[shared device accounts](../../SHARED_DEVICE_ACCOUNTS.md).

| Mobile 390 × 844 | Light | Dark |
| --- | --- | --- |
| English | [Picker](switch-390-en-light.png) | [Picker](switch-390-en-dark.png) |
| Arabic RTL | [Picker](switch-390-ar-light.png) | [Picker](switch-390-ar-dark.png) |

Reviewed Arabic dark render: mirrored title, search and staff selection fit the
dialog; background is visible through the existing frosted backdrop. Tests in
both languages/themes search a teammate, reject a wrong password (clear the
field), then switch and dismiss. Cancel/current-user rows preserve the session.
Theme icon tests verify actual moon/sun assets and zero motion when requested;
Google button test verifies the official asset instead of the person image.

| Screen/component | Visual/responsive | Interactions | Remaining acceptance |
| --- | --- | --- | --- |
| Staff picker/password dialog | Shared glass, 390px bilingual/theme renders; bounded scroll content | Search, password rejection, retry, switch; buttons block duplicate submission | Live staff/device interaction and animation smoothness pending |
| Theme control | Shared 3D sun/moon assets | Follows brightness, reduced motion | Native/browser visual review pending |
| Google actions | Official unmodified colored G; preserved provider text | Existing OAuth/linking behavior unchanged | Actual consent remains pending |
| Account runtime routes | Identity-keyed pages | Old page removed on user change/logout; initial-password/role gates retained | Multi-device signed-in acceptance pending |

No fresh Figma comparison or native capture is claimed. Prior Computer Use
native-pipe/browser-host limitations remain unresolved. Tests and platform builds
are recorded separately from visual and hardware acceptance in the handover.

Web release, Android debug and Windows debug builds pass. Phone updated with
install -r and foregrounded; native Windows reopened after graceful close of the
old build. No private account sign-ins were automated. Existing Worker version
`992a1477-0f64-4da8-a712-98035c11816e` published; 15 HTTP/asset checks pass.

| Artifact | SHA-256 |
| --- | --- |
| Web main.dart.js | `314712915047823fcf9eda24496e7550a918d28a2ee0cb5d444bf45e6f82f47a` |
| Android debug APK | `49044eca32098ab4a2158bcc207ede658c7253c42d28aadb63657380f4a0c150` |
| Windows debug runner EXE | `7b950495154181a51c959c75d2c4c44c402125894a77ef8c1962eb109f820026` |

The Windows runner EXE is unchanged; updated Dart code/assets are adjacent in
the debug build's data directory. Distribute the whole directory, not the EXE alone.
