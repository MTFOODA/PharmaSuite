# Persistent Favorites regression evidence — 2026-12-24

Twelve **widget-test fixture** captures, not hosted customer data or live Figma
comparisons: 1440×900, 768×1024 and390×844, English LTR/Arabic RTL, Light/Dark.
The fictional product and150/120 EGP example are regression values only; no
synthetic published inventory was added to the hosted storefront.

- [Desktop Light English](customer-1440-en-light.png)
- [Desktop Dark Arabic](customer-1440-ar-dark.png)
- [Tablet Light Arabic](customer-768-ar-light.png)
- [Mobile Dark Arabic](customer-390-ar-dark.png)
- [Mobile Light English](customer-390-en-light.png)

Reviewed final desktop/mobile renders: saved-state heart, account-persistence
notice, current price/strikethrough savings, bilingual search and compact layout
are readable without overflow in the tested viewports. Capture command:
`flutter test --dart-define=PHARMA_CAPTURE_FAVORITES=true`.

| Check | Result | Limits |
| --- | --- | --- |
| Shop/Favorites shared visual identity | Widget captures reviewed | Direct Figma/runtime visual parity pending |
| Responsive, RTL/LTR, Light/Dark | All12 viewport/language/theme cases pass | Physical mobile explicitly deferred |
| Interactive save/remove | Mock repository/page recreation and hosted SQL pass | Actual user tap on hosted browser not observed |
| Unknown reply/retry | Same desired state sent again, repeated taps blocked | No retained local password/session copies |
| Account/pharmacy isolation | Hosted rollback and stale-response tests pass | No real account data changed |
| Current prices/availability | Shared server projection; changed-price SQL passes | Checkout/stock reservation still separate/incomplete |
| Motion | Existing shared motion preserved | Reference timing/performance comparison pending |

Computer-use inventory returned empty apps/browsers with native pipe/browser host
unavailable. No side-by-side screenshots or recordings were possible; no visual
completion claim. All-screen checklist remains in the
[previous refinement report](../refinement-2026-12-23/README.md), with Favorites
persistence now implemented by [this feature](../../CUSTOMER_FAVORITES.md).
