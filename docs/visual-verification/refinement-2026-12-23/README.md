# Semantic controls, chart motion and settings — 2026-12-23

Owner screenshots and the pharmaceutical Light/Dark references govern this
refinement. [Interactive reference](https://dairy-cover-39318921.figma.site/).
Available browser/native capture host was unavailable; direct Figma retrieval
failed. These are Flutter widget-test captures with **fictional regression
fixtures**, not real accounts, sales, verified medicines or live runtime/Figma
side-by-side evidence. Desktop runtime separately reached AccountPhase.ready.
Physical mobile installation/testing is deferred by the owner.

## Before/after and dimensions

Before: [previous compact dashboard](../compact-2026-12-21/README.md).
After: 12 dashboard PNGs at 1440×900, 768×1024 and 390×844 in Arabic RTL/English
LTR, Light/Dark, plus four 390×844 Dark orders/alerts captures. Also tested 320px
without capture. Representative images:

- [Desktop Light English](dashboard-1440-en-light.png)
- [Desktop Dark Arabic](dashboard-1440-ar-dark.png)
- [Tablet Light Arabic](dashboard-768-ar-light.png)
- [Mobile Dark Arabic](dashboard-390-ar-dark.png)
- [Mobile Light English](dashboard-390-en-light.png)
- [Orders](orders-390-ar-dark.png), [alerts](alerts-390-en-dark.png)

Reviewed final desktop/mobile captures: bundled axis typography is readable,
icons have meaningful silhouettes, compact metrics remain two per row. Training
531.18 EGP stays separate from commercial 0; the initial commercial curve is
truthfully flat. Images deliberately do not fabricate the reference's revenue.
Capture command: Flutter compact_workspace_test with
`--dart-define=PHARMA_CAPTURE_COMPACT=true`.

## Interaction verification

Regression tests verify mouse selection moves marker/tooltip vertically as well
as horizontally and displays actual daily amounts; intermediate animated counter
values and immediate reduced-motion values; explicit GPS request/manual fields;
radius validation and named-area save. Chart supports touch drag/keyboard arrows.
Timing is provisional shared-system timing (100ms marker, 650ms counter ease-out),
not measured from the unavailable interactive reference. No recording captured.

## Every primary screen

“Shared” means the global icon/theme change applies; it does not establish visual
parity. Earlier screen evidence remains linked from the parent report. No row
claims full live Figma acceptance.

| Screen | Visual fidelity | Responsive | Animation fidelity | Interactions | Remaining differences |
| --- | --- | --- | --- | --- | --- |
| Dashboard | Captured/partial | 320/390/768/1440 tests | Chart/counter tested; Figma pending | Hover/drag/range regression | Live comparison and exact composition pending |
| POS | Shared/partial | Earlier operational tests | Shared reduced motion | Existing server transaction tests | Live visual/hardware review pending |
| Orders | Compact capture/partial | 390 capture | Shared; reference pending | Search/filter/pagination regression | Complete processing workflow remains incomplete |
| Inventory | Shared/partial | Existing tests | Reference pending | Existing inventory RPCs | Live all-viewport comparison pending |
| Smart Shelves | Shared/partial | Existing preview tests | Reference timing pending | Existing location navigation | Actual drawer/highlight parity pending |
| Product Catalog | Shared/partial | Existing tests | Reference pending | Existing provider/search/review | Licensed verified Egypt coverage incomplete |
| Stock Alerts | Compact capture/partial | 390 capture | Shared; reference pending | Search/filter/pagination regression | Live all-viewport comparison pending |
| Suppliers | Shared/partial | Existing tests | Reference pending | Existing purchase/receiving | Live visual acceptance pending |
| Reports | Shared chart/partial | Existing tests | Shared chart tested | Existing server projection | Complete sales reporting scope pending |
| Staff | Shared/partial | Existing tests | Reference pending | Existing protected provisioning/switch | Live visual acceptance pending |
| Settings | Updated form/summary | Compact form tests | Shared; reference pending | GPS/coverage and hosted RPC tested | OS location permission acceptance pending |
| Shop | Shared/partial | Existing tests | Reference pending | Published eligible projection | Live comparison/customer checkout pending |
| Categories | Shared/partial | Existing tests | Reference pending | Existing navigation | Live acceptance pending |
| Favorites | Shared/partial | Existing tests | Reference pending | Existing preview/local behavior | Persistent customer workflow incomplete |
| Cart | Shared/partial | Existing tests | Reference pending | Existing pricing foundation | Full customer checkout incomplete |
| My Orders | Shared/partial | Existing tests | Reference pending | Existing routes | Full customer order workflow incomplete |
| Profile | Shared/partial | Existing tests | Reference pending | Account/security regression | Native passkey acceptance/iOS setup pending |

No phone action was performed. Native passkey enrollment/revocation and OS PIN/
biometric experience need separate acceptance; mocked ceremonies and builds do
not prove hardware behavior. iOS build requires macOS and real Associated Domains.
